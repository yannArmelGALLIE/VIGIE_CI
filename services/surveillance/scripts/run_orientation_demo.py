"""Simulation non clinique, opt-in, sans modifier le démarrage normal."""
import argparse
import sys
from typing import Literal

from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.engine import make_url

from app.schemas.business import AgeGroup, VigilanceLevel
from app.services.orientation import OrientationEngine, RuleSet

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


def check_database(app, target):
    with app.state.database.engine.connect() as conn, conn.begin():
        conn.execute(text('SET TRANSACTION READ ONLY'))
        actual = conn.execute(text('SELECT current_database(), current_user')).one()
        if tuple(actual) != (target, 'vigie_surveillance'):
            raise ValueError('Destination réelle non autorisée.')
        rev = conn.execute(text('SELECT version_num FROM surveillance.alembic_version_surveillance')).scalar_one()
        if rev != '0002_surveillance_data':
            raise ValueError('Migration 0002 requise.')
        for name in ('identity.user_access', 'identity.localities', 'identity.syndromes', 'surveillance.reports'):
            if conn.execute(text('SELECT to_regclass(:name)'), {'name': name}).scalar_one() is None:
                raise ValueError('Dépendance manquante.')
            # Les noms sont des constantes internes, jamais des entrées utilisateur.
            conn.execute(text(f'SELECT * FROM {name} LIMIT 0'))


def main():
    parser = argparse.ArgumentParser(description='VIGIE CI — démonstration technique NON clinique.')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--local-fixtures', action='store_true', help='Réutilise vigie_ci_dev et les JWT fictifs du kit local.')
    mode.add_argument('--cloud-demo', action='store_true', help='Autorise uniquement la base Neon fictive explicitement configurée avec TLS vérifié.')
    parser.add_argument('--confirm-fictitious-data', action='store_true', required=True, help='Confirme une base et des utilisateurs entièrement fictifs.')
    parser.add_argument('--lan', action='store_true', help='Écoute réseau ; uniquement réseau de confiance, pare-feu limité aux coéquipiers et frontend marqué simulation.')
    parser.add_argument('--auto', action='store_true', help='Active la détection automatique uniquement dans cette base.')
    args = parser.parse_args()
    try:
        import uvicorn
        from app.core.config import Settings
        from app.core.logging import logging_config
        from app.main import create_app
        if args.local_fixtures:
            from dev_local.dev import environment, settings_for, verify_db
            _, env = environment(args.auto)
            verify_db(env, migrated=True)
            settings = settings_for(env)
        else:
            settings = Settings(detection_auto_enabled=args.auto)
        target = guard(settings, args.local_fixtures, args.cloud_demo)
        app = create_app(settings)
        check_database(app, target)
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
        uvicorn.run(app, host='0.0.0.0' if args.lan else '127.0.0.1',
                    port=settings.surveillance_port, log_config=logging_config(), access_log=False)
        return 0
    except KeyboardInterrupt:
        return 130
    except Exception as exc:
        # N'afficher ni l'URL de connexion, ni un token, ni les détails SQL.
        print(f'Démarrage refusé ({type(exc).__name__}). Vérifier base fictive, rôle, clés et migrations. Aucun secret affiché.', file=sys.stderr)
        return 1


if __name__ == '__main__':
    raise SystemExit(main())
