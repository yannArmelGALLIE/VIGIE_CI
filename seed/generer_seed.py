#!/usr/bin/env python3
"""Jeu de données de démonstration pour VIGIE CI.

Produit un script SQL insérant 300 signalements fictifs répartis sur
45 jours et les 9 localités du référentiel, avec un foyer concentré
destiné à déclencher une alerte.

Graine fixe : deux exécutions donnent exactement le même jeu.
"""
import json
import random
from datetime import datetime, timedelta, timezone

random.seed(20261206)

SYNDROMES = {
    'acute_diarrhea': 'f390d61b-e9dd-5bf2-a78c-e9f020e471f7',
    'fever_rash':     'c41a2f3c-1207-5d1d-a112-68b5d625a522',
    'fever_cough':    'd1180683-4111-55d5-9d3d-a7776303da76',
    'fever_only':     'cf957a58-f8b1-53bf-9888-9a6296fce397',
}

LOCALITES = {
    'Botro':       '2c14593a-bd57-47ff-b0b8-e5c0a806692b',
    'Bouaké':      '2895637e-8233-4afb-bd95-a45ebe63bdc0',
    'Béoumi':      'afdfa5cf-b285-49cc-ac37-ee96515b0fa2',
    'Dikodougou':  '6f9e9f9f-d87a-48fb-bddc-3008ee470217',
    'Korhogo':     '2e357e86-5eee-4263-93b0-fdd26b6cea23',
    'M’Bengué':    'f6ffc31b-9c4e-49cd-badf-2d64f5f08f77',
    'Sakassou':    '65c57790-2795-489e-aeb7-36a590bf2b50',
    'Sinématiali': 'a20b2a98-a901-48df-86d4-5c26d21e27e5',
    'Tiebissou':   'e20ea11b-1deb-4e6e-a273-88c7ea2568bf',
}

ASC_DEMO = '764b315c-e9ad-5e3f-86e2-4e2db48e7a34'

AGES = ['0-4', '5-14', '15-24', '25-44', '45-64', '65+']
POIDS_AGES = [18, 22, 15, 25, 12, 8]
SEXES = ['female', 'male', 'unspecified']
POIDS_SEXES = [48, 48, 4]
QUESTIONS = ['difficulty_breathing', 'extreme_weakness', 'convulsions']

# Le foyer : un seul syndrome, une seule localité, les 7 derniers jours.
FOYER_LOCALITE = 'Bouaké'
FOYER_SYNDROME = 'acute_diarrhea'
FOYER_TAILLE = 22

MAINTENANT = datetime.now(timezone.utc).replace(microsecond=0)


def niveau(reponses):
    """Même règle que le service : convulsions → élevé, un oui → modéré."""
    if reponses['convulsions']:
        return 'high'
    return 'moderate' if any(reponses.values()) else 'low'


def reponses(force=None):
    if force == 'high':
        r = {k: False for k in QUESTIONS}
        r['convulsions'] = True
        return r
    if force == 'moderate':
        r = {k: False for k in QUESTIONS}
        r[random.choice(QUESTIONS[:2])] = True
        return r
    if force == 'low':
        return {k: False for k in QUESTIONS}
    tirage = random.random()
    return reponses('high' if tirage < .08 else
                    'moderate' if tirage < .3 else 'low')


def signalement(localite, syndrome, jour, heure, source, force=None):
    cree = MAINTENANT - timedelta(days=jour, hours=heure,
                                  minutes=random.randint(0, 59))
    debut = (cree - timedelta(days=random.randint(0, 3))).date()
    r = reponses(force)
    return {
        'syndrome_id': SYNDROMES[syndrome],
        'locality_id': LOCALITES[localite],
        'onset_date': debut.isoformat(),
        'age_group': random.choices(AGES, POIDS_AGES)[0],
        'sex': random.choices(SEXES, POIDS_SEXES)[0],
        'household_count': random.choices([1, 2, 3, 4, 5, 6],
                                          [30, 28, 20, 12, 7, 3])[0],
        'severity_answers': r,
        'vigilance_level': niveau(r),
        'source': source,
        'reported_by': ASC_DEMO if source == 'asc' else None,
        'created_at': cree.isoformat(),
    }


lignes = []

# 1. Bruit de fond : 45 jours, 9 localités, 4 syndromes.
for jour in range(45, 0, -1):
    for localite in LOCALITES:
        # Bouaké est la plus peuplée, elle remonte plus de cas.
        base = 2 if localite == 'Bouaké' else 1
        for _ in range(random.choices([0, 1, 2], [40, 40, 20])[0] * base):
            syndrome = random.choice(list(SYNDROMES))
            # On garde la moyenne de référence du couple du foyer très
            # basse, sinon le seuil ne se détachera pas.
            if localite == FOYER_LOCALITE and syndrome == FOYER_SYNDROME \
                    and jour > 7 and random.random() > .15:
                continue
            source = 'asc' if (localite == 'Bouaké' and random.random() < .55) \
                or random.random() < .12 else 'citizen'
            lignes.append(signalement(localite, syndrome, jour,
                                      random.randint(7, 19), source))

# 2. Le foyer, sur les 7 derniers jours, en montée.
for index in range(FOYER_TAILLE):
    jour = random.choices([6, 5, 4, 3, 2, 1], [1, 2, 3, 4, 6, 6])[0]
    force = random.choices(['low', 'moderate', 'high'], [3, 5, 2])[0]
    lignes.append(signalement(FOYER_LOCALITE, FOYER_SYNDROME, jour,
                              random.randint(7, 19),
                              'asc' if index % 2 == 0 else 'citizen', force))

# 3. Complément jusqu'à 300, hors du couple du foyer.
autres = [l for l in LOCALITES if l != FOYER_LOCALITE]
while len(lignes) < 300:
    localite = random.choice(autres)
    syndrome = random.choice(list(SYNDROMES))
    lignes.append(signalement(localite, syndrome,
                              random.randint(1, 45), random.randint(7, 19),
                              'asc' if random.random() < .2 else 'citizen'))

lignes.sort(key=lambda r: r['created_at'])


def sql(valeur):
    if valeur is None:
        return 'NULL'
    return "'" + str(valeur).replace("'", "''") + "'"


with open('seed_signalements.sql', 'w', encoding='utf-8') as f:
    f.write(f"""-- VIGIE CI — jeu de données de démonstration
-- Généré le {MAINTENANT.date()} — {len(lignes)} signalements fictifs
-- 45 jours, 9 localités, foyer de {FOYER_SYNDROME} à {FOYER_LOCALITE}
-- sur les 7 derniers jours.
--
-- À EXÉCUTER DANS UNE TRANSACTION, et à relire avant :
--   les noms de colonnes supposés sont ceux de ReportResponse
--   (OpenAPI). Si votre table diffère, adaptez l'en-tête INSERT.
--
BEGIN;

INSERT INTO surveillance.reports
  (syndrome_id, locality_id, onset_date, age_group, sex,
   household_count, severity_answers, vigilance_level, source,
   reported_by, created_at)
VALUES
""")
    corps = []
    for r in lignes:
        corps.append(
            "  (" + ", ".join([
                sql(r['syndrome_id']) + "::uuid",
                sql(r['locality_id']) + "::uuid",
                sql(r['onset_date']) + "::date",
                sql(r['age_group']),
                sql(r['sex']),
                str(r['household_count']),
                sql(json.dumps(r['severity_answers'])) + "::jsonb",
                sql(r['vigilance_level']),
                sql(r['source']),
                (sql(r['reported_by']) + "::uuid") if r['reported_by'] else 'NULL',
                sql(r['created_at']) + "::timestamptz",
            ]) + ")")
    f.write(",\n".join(corps))
    f.write(";\n\nCOMMIT;\n")

with open('seed_signalements.json', 'w', encoding='utf-8') as f:
    json.dump(lignes, f, ensure_ascii=False, indent=1)

# Récapitulatif
from collections import Counter
par_loc = Counter(next(n for n, i in LOCALITES.items()
                       if i == r['locality_id']) for r in lignes)
foyer = [r for r in lignes
         if r['locality_id'] == LOCALITES[FOYER_LOCALITE]
         and r['syndrome_id'] == SYNDROMES[FOYER_SYNDROME]]
recents = [r for r in foyer
           if (MAINTENANT - datetime.fromisoformat(r['created_at'])).days < 7]
print(f"{len(lignes)} signalements")
print(f"  ASC          : {sum(1 for r in lignes if r['source'] == 'asc')}")
print(f"  jours        : {len({r['created_at'][:10] for r in lignes})}")
print(f"  localités    : {len(par_loc)}")
print(f"  foyer        : {len(recents)} sur 7 jours, "
      f"{len(foyer) - len(recents)} sur les 38 précédents")
for n, c in par_loc.most_common():
    print(f"     {n:14} {c}")
