"""Complément FICTIF au seed de démonstration ; ajoute seulement, ne modifie ni ne supprime rien.

- Signalements ASC (source='asc', reported_by) des comptes ASC fournis, dans leur localité.
- Bruit de fond citoyen sur une localité sans données (ex. Tiebissou).
- Un message de prévention publié, rattaché à l'alerte validée du foyer (donc prioritaire).

Par défaut : lecture seule (aperçu + projection de détection). --apply pour insérer.
Identifiants déterministes (uuid5) : relancer n'ajoute jamais de doublon.
"""
import argparse
from collections import Counter
from datetime import UTC, date, datetime, time, timedelta
from decimal import Decimal
import json
import random
from uuid import UUID, uuid5
from sqlalchemy import text
from sqlalchemy.orm import Session
from app.core.config import Settings
from app.core.database import build_engine
from app.models import MessageLocality, PreventionMessage, Report

NAMESPACE = UUID('5b0c1a52-6f0e-4a7e-9a39-d3e6c0a1f7c4')
CODES = ('acute_diarrhea', 'fever_cough', 'fever_only', 'fever_rash')
AGES = (('0-4', 20), ('5-14', 20), ('15-24', 18), ('25-44', 22), ('45-64', 13), ('65+', 7))
SEXES = (('female', 48), ('male', 47), ('unspecified', 5))
DAYS = 45


def pick(rng, weighted):
    return rng.choices([v for v, _ in weighted], [w for _, w in weighted])[0]


def answers(level):
    # Réponses du moteur de démonstration cohérentes avec le niveau (données fictives).
    return {'difficulty_breathing': level == 'moderate', 'extreme_weakness': False, 'convulsions': level == 'high'}


def row(rng, key, locality_id, syndrome_id, days_ago, as_of, *, author=None, levels=(50, 35, 15)):
    created = datetime.combine(as_of - timedelta(days=days_ago), time(rng.randint(6, 20), rng.randrange(60), rng.randrange(60)), UTC)
    level = rng.choices(('low', 'moderate', 'high'), levels)[0]
    return dict(id=uuid5(NAMESPACE, key), locality_id=locality_id, syndrome_id=syndrome_id,
                onset_date=created.date() - timedelta(days=rng.randrange(4)),
                age_group=pick(rng, AGES), sex=pick(rng, SEXES), household_count=rng.randint(1, 6),
                severity_answers=answers(level), vigilance_level=level,
                source='asc' if author else 'citizen', reported_by=author, created_at=created)


def spread(n):
    # Jours 1..45 régulièrement espacés : aucun pic artificiel hors foyer.
    return [1 + (k * DAYS) // n for k in range(n)]


def generate(as_of, outbreak, syndromes, asc_ids, background_locality, *, seed, outbreak_code, asc_outbreak, asc_per_syndrome, background_per_syndrome):
    rng = random.Random(seed)
    rows = []
    asc = sorted(asc_ids, key=str)
    # 1) ASC : foyer confirmé sur le terrain, dans la fenêtre récente (jours 1..7).
    for k in range(asc_outbreak):
        rows.append(row(rng, f'asc-outbreak-{k}', outbreak, syndromes[outbreak_code], 1 + k % 7, as_of,
                        author=asc[k % len(asc)], levels=(25, 45, 30)))
    # 2) ASC : activité courante sur les autres syndromes, sur 45 jours.
    for code in CODES:
        if code == outbreak_code:
            continue
        for k, d in enumerate(spread(asc_per_syndrome)):
            rows.append(row(rng, f'asc-{code}-{k}', outbreak, syndromes[code], d, as_of, author=asc[k % len(asc)]))
    # 3) Bruit de fond citoyen sur la localité sans données.
    if background_locality is not None:
        for code in CODES:
            for k, d in enumerate(spread(background_per_syndrome)):
                rows.append(row(rng, f'bg-{background_locality}-{code}-{k}', background_locality, syndromes[code], d, as_of))
    return rows


def projection(db, rows, pairs, settings, as_of):
    """Rejoue le calcul P-O4 (mêmes fenêtres, même seuil) avec les lignes existantes + nouvelles."""
    out = []
    window = settings['window_days']
    for check in (as_of, as_of + timedelta(days=1)):
        end = datetime.combine(check, time.min, UTC)
        recent_start, ref_start = end - timedelta(days=window), end - timedelta(days=5 * window)
        for (loc, syn), label in pairs.items():
            existing = db.execute(text(
                'SELECT count(*) FILTER (WHERE created_at >= :r), count(*) FILTER (WHERE created_at < :r) '
                'FROM surveillance.reports WHERE locality_id=:l AND syndrome_id=:s AND created_at >= :a AND created_at < :e'),
                dict(r=recent_start, a=ref_start, e=end, l=loc, s=syn)).one()
            new = [r for r in rows if r['locality_id'] == loc and r['syndrome_id'] == syn and ref_start <= r['created_at'] < end]
            recent = existing[0] + sum(r['created_at'] >= recent_start for r in new)
            reference = existing[1] + sum(r['created_at'] < recent_start for r in new)
            average = Decimal(reference) / 4
            threshold = max(Decimal(settings['minimum_reports']), settings['multiplier'] * average)
            out.append(dict(as_of=check.isoformat(), pair=label, recent=recent, reference_average=float(average),
                            threshold=float(threshold), above=recent >= threshold))
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--outbreak-locality-id', type=UUID, required=True)
    p.add_argument('--outbreak-syndrome', choices=CODES, default='acute_diarrhea')
    p.add_argument('--demo-asc-id', type=UUID, action='append', required=True, help='Compte ASC fictif de la localité du foyer ; répétable.')
    p.add_argument('--supervisor-id', type=UUID, help='Superviseur fictif du district, auteur du message rattaché à l\'alerte.')
    p.add_argument('--background-locality-id', type=UUID, help='Localité sans données à alimenter (bruit de fond citoyen).')
    p.add_argument('--asc-outbreak', type=int, default=12)
    p.add_argument('--asc-per-syndrome', type=int, default=18)
    p.add_argument('--background-per-syndrome', type=int, default=10)
    p.add_argument('--seed', type=int, default=2026)
    p.add_argument('--apply', action='store_true', help='Insérer, après autorisation du propriétaire de la base.')
    a = p.parse_args()
    as_of = datetime.now(UTC).date()
    engine = build_engine(Settings(db_connect_timeout=20))
    try:
        with Session(engine) as db, db.begin():
            if not a.apply:
                db.execute(text('SET TRANSACTION READ ONLY'))
            q = lambda sql, **k: db.execute(text(sql), k)
            loc = q('SELECT id,name,district_id FROM identity.localities WHERE id=:id AND is_active', id=a.outbreak_locality_id).mappings().one_or_none()
            if loc is None:
                raise ValueError('Localité du foyer absente ou inactive.')
            syndromes = {c: i for i, c in q('SELECT id,code FROM identity.syndromes WHERE is_active').all() if c in CODES}
            if set(syndromes) != set(CODES):
                raise ValueError('Les 4 syndromes contractuels doivent être actifs.')
            for asc in a.demo_asc_id:
                ok = q("SELECT 1 FROM identity.user_access WHERE id=:id AND role='asc' AND is_active AND locality_id=:l", id=asc, l=loc['id']).scalar()
                if not ok:
                    raise ValueError('Compte ASC invalide ou hors de la localité du foyer.')
            bg = None
            if a.background_locality_id:
                bg = q('SELECT id FROM identity.localities WHERE id=:id AND is_active', id=a.background_locality_id).scalar()
                if bg is None:
                    raise ValueError('Localité de bruit de fond absente ou inactive.')
            settings = q('SELECT window_days,multiplier,minimum_reports FROM surveillance.alert_settings WHERE district_id=:d', d=loc['district_id']).mappings().one_or_none()
            settings = dict(settings) if settings else dict(window_days=7, multiplier=Decimal(2), minimum_reports=5)

            rows = generate(as_of, loc['id'], syndromes, a.demo_asc_id, bg, seed=a.seed, outbreak_code=a.outbreak_syndrome,
                            asc_outbreak=a.asc_outbreak, asc_per_syndrome=a.asc_per_syndrome, background_per_syndrome=a.background_per_syndrome)
            present = set(q('SELECT id FROM surveillance.reports WHERE id = ANY(:ids)', ids=[r['id'] for r in rows]).scalars())
            missing = [r for r in rows if r['id'] not in present]

            names = {v: k for k, v in syndromes.items()}
            pairs = {(loc['id'], s): f"{loc['name']}/{c}" for c, s in syndromes.items()}
            if bg is not None:
                pairs.update({(bg, s): f'fond/{c}' for c, s in syndromes.items()})
            proj = projection(db, missing, pairs, settings, as_of)
            unexpected = [p_ for p_ in proj if p_['above'] and not p_['pair'].endswith('/' + a.outbreak_syndrome)]

            message = None
            if a.supervisor_id:
                sup = q("SELECT 1 FROM identity.user_access WHERE id=:id AND role='supervisor' AND is_active AND district_id=:d", id=a.supervisor_id, d=loc['district_id']).scalar()
                if not sup:
                    raise ValueError('Superviseur invalide ou hors du district du foyer.')
                alert = q("SELECT id FROM surveillance.alerts WHERE locality_id=:l AND syndrome_id=:s AND status='validated' ORDER BY updated_at DESC LIMIT 1",
                          l=loc['id'], s=syndromes[a.outbreak_syndrome]).scalar()
                if alert is None:
                    raise ValueError('Aucune alerte validée sur le foyer : valider l\'alerte avant de rattacher un message.')
                mid = uuid5(NAMESPACE, f'message-alert-{alert}')
                exists = q('SELECT 1 FROM surveillance.prevention_messages WHERE id=:id', id=mid).scalar()
                message = dict(id=str(mid), alert_id=str(alert), already_present=bool(exists))
                if a.apply and not exists:
                    now = datetime.now(UTC)
                    db.add(PreventionMessage(id=mid, alert_id=alert, syndrome_id=syndromes[a.outbreak_syndrome], status='published',
                        title='[DÉMO] Diarrhées à Bouaké : eau sûre et lavage des mains',
                        content=('Message de démonstration, données fictives. Buvez de l\'eau traitée ou bouillie, lavez-vous les mains '
                                 'au savon avant de manger et après les toilettes. En cas de diarrhée importante, de vomissements '
                                 'ou de signes de déshydratation, rendez-vous au centre de santé le plus proche.'),
                        source_url='https://www.who.int/fr/news-room/fact-sheets/detail/cholera',
                        created_by=a.supervisor_id, published_by=a.supervisor_id, published_at=now))
                    db.flush()
                    db.add(MessageLocality(message_id=mid, locality_id=loc['id']))

            if a.apply:
                if unexpected:
                    raise ValueError('Projection : une alerte non prévue serait créée ; rien n\'est inséré.')
                db.execute(text('LOCK TABLE surveillance.reports IN SHARE ROW EXCLUSIVE MODE'))
                db.add_all(Report(**r) for r in missing)
                db.flush()

            print(json.dumps(dict(
                mode='applied' if a.apply else 'dry-run', as_of=as_of.isoformat(), generated=len(rows), new_rows=len(missing),
                by_source=dict(Counter(r['source'] for r in rows)), by_author=dict(Counter(str(r['reported_by']) for r in rows if r['reported_by'])),
                by_syndrome=dict(Counter(names[r['syndrome_id']] for r in rows)),
                by_level=dict(Counter(r['vigilance_level'] for r in rows)),
                detection_settings={k: str(v) for k, v in settings.items()},
                projection=[p_ for p_ in proj], unexpected_alerts=len(unexpected), message=message,
            ), ensure_ascii=False, indent=1))
    except ValueError as exc:
        raise SystemExit(str(exc)) from None
    finally:
        engine.dispose()


if __name__ == '__main__':
    main()
