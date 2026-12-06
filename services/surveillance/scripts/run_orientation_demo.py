"""Simulation non clinique, opt-in, sans modifier le démarrage normal."""
import argparse
import sys
from typing import Literal

from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.engine import make_url

from app.schemas.business import AgeGroup, VigilanceLevel
from app.services.orientation import OrientationEngine, RuleSet
from app.core.database_diagnostics import emit, runtime_info, safe_failure

CODES = ['acute_diarrhea', 'fever_cough', 'fever_only', 'fever_rash']
DEMO_VERSION = 'DEMO-FICTIVE-1'
# Destination cloud explicitement autorisee, reservee aux donnees fictives.
CLOUD_DEMO_HOST = 'ep-raspy-rain-bepbfta4.c-9.us-east-2.aws.neon.tech'
CLOUD_DEMO_DATABASE = 'vigie_ci_db'
CLOUD_QUERY_KEYS = {'sslmode', 'sslrootcert', 'channel_binding', 'connect_timeout'}
DEMO_NOTICE = ('SIMULATION — données fictives uniquement. Aucun niveau ni message '
               'ne constitue une évaluation sanitaire. Cet outil ne pose pas de diagnostic.')
KEYS = {'demo_fictif', 'demo_niveau_eleve', 'demo_niveau_modere'}


class DemoRuleSet(RuleSet):
    # Un statut distinct : aucune fausse validation clinique.
    status: Literal['demo_only'] = 'demo_only'


class DemoOrientation(OrientationEngine):
    def evaluate(self, syndrome, answers, age_group):
        if syndrome not in CODES or age_group not in set(AgeGroup):
            raise HTTPException(503)
        if (set(answers) != KEYS or any(type(v) is not bool for v in answers.values())
                or answers['demo_fictif'] is not True):
            raise HTTPException(422)
        # Deux sélecteurs de scénario, PAS des signes ou questions cliniques.
        for rule in sorted(self.config.rules, key=lambda r: r.priority):
            if all(answers[k] == v for k, v in rule.answers.items()):
                return rule.level, next(l.message for l in self.config.levels if l.code == rule.level)
        raise HTTPException(503)

    def public_rules(self):
        body = super().public_rules()
        body['disclaimer'] = DEMO_NOTICE
        return body


def demo_engine():
    questions = [
        ('demo_fictif', 'SIMULATION : je confirme que ce signalement est entièrement fictif.'),
        ('demo_niveau_eleve', 'SIMULATION : sélectionner le scénario technique « élevé » ?'),
        ('demo_niveau_modere', 'SIMULATION : sélectionner le scénario technique « modéré » ? (si élevé = non)'),
    ]
    labels = {'low': 'faible', 'moderate': 'modéré', 'high': 'élevé'}
    patterns = [
        ('high', {'demo_fictif': True, 'demo_niveau_eleve': True}),
        ('moderate', {'demo_fictif': True, 'demo_niveau_eleve': False, 'demo_niveau_modere': True}),
        ('low', {'demo_fictif': True, 'demo_niveau_eleve': False, 'demo_niveau_modere': False}),
    ]
    config = DemoRuleSet(
        version=DEMO_VERSION, status='demo_only', approval_reference=None, source_urls=[],
        questions=[dict(key=k, label=label, syndrome_codes=CODES) for k,label in questions],
        levels=[dict(code=code, label='SIMULATION — ' + labels[code],
                     message='SIMULATION — scénario ' + labels[code] + '. Aucun conseil médical ; aucune conclusion sur votre santé.')
                for code in ('low', 'moderate', 'high')],
        rules=[dict(priority=i, description='Sélecteur de scénario FICTIF : ' + labels[code],
                    level=code, syndrome_codes=CODES, age_groups=list(AgeGroup), answers=answers)
               for i,(code, answers) in enumerate(patterns, 1)],
    )
    return DemoOrientation(config)


def guard(settings, local_fixtures, cloud_demo=False):
    url = make_url(settings.surveillance_database_url.get_secret_value())
    if local_fixtures and cloud_demo:
        raise ValueError('Modes de simulation incompatibles.')
    if settings.app_env != 'development' or url.username != 'vigie_surveillance':
        raise ValueError('Environnement ou rôle de simulation non autorisé.')

    if cloud_demo:
        if (url.drivername != 'postgresql+psycopg'
                or url.host != CLOUD_DEMO_HOST
                or url.database != CLOUD_DEMO_DATABASE
                or url.port not in (None, 5432)
                or set(url.query) - CLOUD_QUERY_KEYS
                or url.query.get('sslmode') != 'verify-full'):
            raise ValueError('Destination cloud ou configuration TLS non autorisée.')
        return CLOUD_DEMO_DATABASE

    target = 'vigie_ci_dev' if local_fixtures else 'vigie_ci_demo'
    if url.database != target or url.host not in ('localhost', '127.0.0.1', '::1'):
        raise ValueError('Simulation réservée à une base fictive locale dédiée.')
    return target


def check_database(app, target, progress=None):
    def step(name):
        if progress is not None:
            progress(name)
    step('db_connect')
    with app.state.database.engine.connect() as conn, conn.begin():
        step('db_read_only')
        conn.execute(text('SET TRANSACTION READ ONLY'))
        step('db_destination_and_role')
        actual = conn.execute(text('SELECT current_database(), current_user')).one()
        if tuple(actual) != (target, 'vigie_surveillance'):
            raise ValueError('Destination réelle non autorisée.')
        step('db_migration')
        rev = conn.execute(text('SELECT version_num FROM surveillance.alembic_version_surveillance')).scalar_one()
        if rev != '0002_surveillance_data':
            raise ValueError('Migration 0002 requise.')
        for name in ('identity.user_access', 'identity.localities', 'identity.syndromes', 'surveillance.reports'):
            step('db_dependency_' + name.replace('.', '_'))
            if conn.execute(text('SELECT to_regclass(:name)'), {'name': name}).scalar_one() is None:
                raise ValueError('Dépendance manquante.')
            # Les noms sont des constantes internes, jamais des entrées utilisateur.
            conn.execute(text(f'SELECT * FROM {name} LIMIT 0'))
        step('db_client_tls')
        # Neon termine TLS au proxy : pg_stat_ssl décrit l'autre segment.
        tls = bool(conn.connection.driver_connection.pgconn.ssl_in_use)
        if app.state.database.engine.url.query.get('sslmode') == 'verify-full' and not tls:
            raise ValueError('TLS client requis.')
        emit('database_checks_passed', migration='0002_surveillance_data', client_tls=tls,
             transaction_read_only=conn.scalar(text('SHOW transaction_read_only')) == 'on')


def audit_permissions(app, progress):
    """Métadonnées seulement ; aucune lecture de données métier ou de hash."""
    progress('db_permissions_inventory')
    names = ('identity.users', 'identity.districts', 'identity.localities',
             'identity.syndromes', 'identity.user_access', 'surveillance.reports',
             'surveillance.alerts', 'surveillance.alert_history', 'surveillance.alert_settings',
             'surveillance.alert_detection_state', 'surveillance.prevention_messages',
             'surveillance.message_localities')
    with app.state.database.engine.connect() as conn, conn.begin():
        conn.execute(text('SET TRANSACTION READ ONLY'))
        for name in names:
            exists = conn.scalar(text('SELECT to_regclass(:name) IS NOT NULL'), {'name': name})
            rights = {}
            if exists:
                for privilege in ('SELECT', 'INSERT', 'UPDATE', 'DELETE'):
                    rights[privilege.lower()] = conn.scalar(text(
                        'SELECT has_table_privilege(current_user,:name,:privilege)'),
                        {'name': name, 'privilege': privilege})
            emit('database_object_permissions', object=name, exists=exists, **rights)


def main():
    parser = argparse.ArgumentParser(description='VIGIE CI — démonstration technique NON clinique.')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--local-fixtures', action='store_true', help='Réutilise vigie_ci_dev et les JWT fictifs du kit local.')
    mode.add_argument('--cloud-demo', action='store_true', help='Autorise uniquement la base Neon fictive explicitement configurée avec TLS vérifié.')
    parser.add_argument('--confirm-fictitious-data', action='store_true', required=True, help='Confirme une base et des utilisateurs entièrement fictifs.')
    parser.add_argument('--lan', action='store_true', help='Écoute réseau ; uniquement réseau de confiance, pare-feu limité aux coéquipiers et frontend marqué simulation.')
    parser.add_argument('--auto', action='store_true', help='Active la détection automatique uniquement dans cette base.')
    parser.add_argument('--diagnose-db', action='store_true', help='Vérification DB en lecture seule puis sortie ; aucun serveur ni moteur de détection lancé.')
    args = parser.parse_args()
    stage = 'configuration'
    app = None
    def progress(name):
        nonlocal stage
        stage = name
        emit('startup_stage', stage=stage)
    try:
        import uvicorn
        from app.core.config import Settings
        from app.core.logging import logging_config
        from app.main import create_app
        if args.diagnose_db and args.local_fixtures:
            # Le kit local peut générer des clés ; ne jamais l'appeler en diagnostic.
            raise ValueError('Diagnostic : fournir la configuration existante sans kit local.')
        if args.local_fixtures:
            from dev_local.dev import environment, settings_for, verify_db
            _, env = environment(args.auto)
            verify_db(env, migrated=True)
            settings = settings_for(env)
        else:
            settings = Settings(detection_auto_enabled=args.auto and not args.diagnose_db)
        progress('simulation_guard')
        target = guard(settings, args.local_fixtures, args.cloud_demo)
        progress('app_configuration')
        app = create_app(settings)
        emit('database_runtime', **runtime_info(settings, app.state.database.engine))
        check_database(app, target, progress)
        if args.diagnose_db:
            audit_permissions(app, progress)
            emit('database_diagnostic_complete', startup_checks_passed=True, automatic_detection_started=False)
            return 0
        progress('demo_configuration')
        app.state.orientation = demo_engine()
        app.title = 'VIGIE CI — SIMULATION NON CLINIQUE'
        app.description = DEMO_NOTICE

        @app.middleware('http')
        async def label_demo(request, call_next):
            response = await call_next(request)
            response.headers['X-Orientation-Status'] = 'demo_only'
            response.headers['Cache-Control'] = 'no-store'
            return response

        print(f'SIMULATION NON CLINIQUE — {target} — aucun conseil médical. Données fictives uniquement.', flush=True)
        progress('uvicorn_start')
        uvicorn.run(app, host='0.0.0.0' if args.lan else '127.0.0.1',
                    port=settings.surveillance_port, log_config=logging_config(), access_log=False)
        return 0
    except KeyboardInterrupt:
        return 130
    except Exception as exc:
        # N'afficher ni l'URL de connexion, ni un token, ni les détails SQL.
        emit('startup_failed', stage=stage, **safe_failure(exc))
        return 1
    finally:
        if app is not None:
            app.state.database.engine.dispose()


if __name__ == '__main__':
    raise SystemExit(main())
