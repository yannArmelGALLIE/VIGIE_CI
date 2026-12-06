# VIGIE CI — Surveillance Service

## Mission 03 — Sécurité réutilisable

`app/core/security.py` valide uniquement des JWT RS256 avec la clé publique
configurée, issuer `vigie-ci-auth`, audience unique `vigie-ci-api`, expiration,
date d'émission et les neuf claims obligatoires. Les UUID, types, rôles et
rattachements sont contrôlés. Aucun token utilisateur n'est émis par Surveillance.
Les clés privées générées en mémoire dans les tests sont exclusivement fictives.

À chaque requête authentifiée, `identity.user_access` fournit l'activité et les
droits courants. Compte absent/désactivé, droits modifiés ou rattachement ASC
incohérent : 401. Vue, référentiel ou clé publique indisponible : 503, accès refusé.
Aucun cache des droits, aucune lecture de `identity.users` ou de `password_hash`.
Le username du contexte vient du JWT signé : la vue contractuelle ne l'expose pas
et ne permet donc pas de vérifier un renommage courant. Il ne sert jamais à autoriser.

Dépendances disponibles : `required_user`, `optional_user`, `require_roles(...)`,
`require_asc`, `require_supervisor`, `optional_reporter` (citoyen ou ASC uniquement).
Un en-tête Authorization invalide, vide, dupliqué ou non Bearer est rejeté même
sur une route utilisant `optional_user`. L'absence d'en-tête seule autorise l'anonymat.
Un administrateur n'hérite d'aucun droit sanitaire.

Exemple à intégrer à un futur routeur (aucune route métier n'est ajoutée ici) :
```python
from typing import Annotated
from fastapi import Depends
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.security import UserContext, require_roles, require_supervisor
from app.core.authorization import scoped_reports, scoped_alerts, check_filters

def reports_query(
    user: Annotated[UserContext, Depends(require_roles("asc", "supervisor"))],
    db: Annotated[Session, Depends(get_db)],
):
    return db.scalars(scoped_reports(user)).all()
```

`scoped_reports` impose la localité ASC ou le district superviseur.
`scoped_alerts` et `scoped_messages` sont réservés au superviseur. Pour les messages,
toutes les cibles doivent appartenir au district ; un message sans cible est exclu.
`locality_scope` est réutilisable dans les agrégats du tableau de bord ; protéger
alors l'endpoint avec `require_supervisor`. `check_filters` rejette les filtres
explicitement hors périmètre (403) ; il ne remplace pas le filtre SQL obligatoire.
`check_message_targets` contrôle chaque cible d'une création/modification.
`get_report`, `get_alert` et `get_message` prennent le contexte utilisateur et
l'UUID, imposent leur propre filtre et renvoient 404 pour une ressource absente
ou hors périmètre.

Les exceptions réutilisent l'enveloppe standard et `WWW-Authenticate: Bearer`.
Aucun token, payload ou message SQL n'est journalisé par ces composants.
Les opérations métier futures devront vérifier rôles, périmètres et ressources
dans la même unité de travail avant toute écriture.

Permissions runtime nécessaires : USAGE sur `identity`, SELECT sur
`identity.user_access(id,role,district_id,locality_id,is_active)` et
`identity.localities(id,district_id)` ; les autres lectures de référentiels suivront
les besoins métier. Aucun SELECT sur les hashes ni droit d'écriture Identity.
Le rôle de migration conserve ses droits REFERENCES séparés des besoins runtime.

Inspection Mission 03 : `vigie_ci` reste en 0001, schémas public/surveillance,
aucun Identity. Les routes protégées dépendront de la création de la vue et des
référentiels par backend-1. Aucune migration principale exécutée.

Tests : les commandes de la section Tests restent valables ; le lanceur isolé
exécute les 149 tests précédents et les nouveaux tests JWT, HTTP, rôles et périmètres.
Mission 04 : connecter les composants aux endpoints à définir, obtenir clé publique
et tokens d'intégration Auth, provisionner les lectures limitées, puis appliquer
0002 uniquement après autorisation. Faire valider les règles d'orientation avant P-O2.

Proposition JOURNAL_IA : « Mission 03 — Codex — validation JWT RS256, contrôle
du compte courant via user_access, dépendances de rôles et périmètres SQL ; tests
sur PostgreSQL isolé, sans route de contournement, migration principale ou commit.
Résultats exacts dans le compte rendu Mission 03. »

Mission 02 : données métier, schémas JSON et migrations PostgreSQL. Python 3.12,
FastAPI, SQLAlchemy 2 synchrone, Psycopg 3, Alembic et Pydantic 2.
Branche : `feature/backend-2`. Périmètre : `services/surveillance/` uniquement.
Aucun endpoint métier, moteur statistique ou protocole médical n'est implémenté.

## État et contrats

Les contrats v1.0 du 5 décembre 2026 ont été relus intégralement depuis
`VIGIE_CI_Contrats_Techniques.zip`, faute de fichiers dans `docs/` au début de la
mission. Ils portent encore la mention « proposition à valider ». L'équipe doit
valider et versionner les documents communs ; ce service ne les modifie pas.
La branche explicitement demandée prévaut sur `feature/surveillance` proposé
par le contrat. Les fonctionnalités P-O1 à P-O8 ne sont pas encore exposées.

Inspection locale en lecture seule : la base `vigie_ci` possédait `public`,
`surveillance` et seulement `surveillance.alembic_version_surveillance`, en révision
`0001_service_bootstrap`. Le schéma `identity` était absent. Le rôle
`vigie_surveillance` disposait de USAGE/CREATE sur `surveillance`, sans être
superutilisateur et sans CREATEDB/CREATEROLE. **La migration 0002 n'a pas été
appliquée à cette base.**

## Organisation

```text
app/main.py                    fabrique FastAPI, démarrage sans DDL
app/core/                      configuration, sessions, erreurs, logs, filtres Alembic
app/models/base.py             Base et convention de nommage
app/models/entities.py         sept modèles et descripteurs de références Identity
app/schemas/common.py          enveloppe d'erreur réutilisée
app/schemas/business.py        entrées, réponses, enums, pagination
app/routers/health.py          seule route applicative actuelle
migrations/versions/0001_*     migration initiale inchangée
migrations/versions/0002_*     DDL PostgreSQL figé et protections historiques
scripts/run.py                serveur et journalisation sans données sensibles
scripts/test_postgresql.py    tests sur un cluster éphémère isolé
tests/identity_fixture.sql    fixtures Auth : tests uniquement
tests/unit/                   tests sans base réelle
tests/integration/            contraintes, ORM, migrations sur PostgreSQL
```

## Tables et relations

Toutes les tables métier appartiennent à `surveillance` ; les FK utilisent
`ON DELETE RESTRICT`. Les identifiants simples sont des UUID générés avec `uuid4`
par SQLAlchemy côté serveur. Les INSERT SQL bruts doivent fournir ces UUID.
Les horodatages sont des `TIMESTAMPTZ`, avec sessions PostgreSQL configurées en UTC.

| Table | Relations et contraintes principales |
|---|---|
| `reports` | FK vers `identity.syndromes`, `identity.localities`, `identity.users` facultatif ; âge/sexe/source/vigilance normalisés, foyer >= 1, JSONB de booléens ; citoyen sans auteur, ASC avec auteur |
| `alerts` | FK localité/syndrome ; statuts contrôlés, compteurs et statistiques non négatifs, paramètres utilisés positifs, snapshot immuable |
| `alert_history` | FK alerte et auteur Identity facultatif ; statuts contrôlés, commentaire humain non blanc, historique append-only |
| `alert_settings` | district unique ; fenêtre 1..9, quatre périodes, multiplicateur > 0, minimum >= 1 ; auteur facultatif |
| `alert_detection_state` | PK composite localité/syndrome ; booléen `above_threshold` false par défaut et date de dernière évaluation |
| `prevention_messages` | FK syndrome, alerte facultative, créateur et publieur ; statuts draft/published/archived ; auteur et date requis à la publication |
| `message_localities` | PK composite message/localité ; index inverse pour rechercher les messages d'une localité |

Relations ORM internes : `Alert.history`, `Alert.messages`,
`PreventionMessage.locality_links` et leurs relations inverses. Pas de cascade
de suppression des données historiques. Les quatre tables Identity n'ont que
des descripteurs SQLAlchemy de leur colonne `id` pour résoudre les FK : ce ne sont
pas des modèles Auth et aucune migration Surveillance ne les crée ou les modifie.
Ne jamais appeler `Base.metadata.create_all()` : cette méthode est proscrite pour
le démarrage et le provisionnement ; employer exclusivement les migrations.

Index :
- `reports(locality_id, syndrome_id, created_at)` et `reports(created_at)` ;
- `alerts(locality_id, status)` ;
- index unique partiel `uq_alerts_active_pair` sur `(locality_id, syndrome_id)`
  pour `status IN ('pending','validated')` ;
- `alert_history(alert_id, created_at)` ;
- `message_localities(locality_id, message_id)`.

Un trigger PostgreSQL interdit la réécriture des métriques, fenêtres, couple
localité/syndrome et date de détection d'une alerte. Un autre interdit UPDATE/DELETE
sur `alert_history`. Leur DDL est figé dans 0002 et supprimé par son downgrade.
L'état anti-doublon est stocké, mais l'algorithme de franchissement/verrouillage
n'est pas encore implémenté. L'index protège immédiatement contre deux alertes actives.

## Schémas JSON et responsabilités

Les champs supplémentaires sont interdits via `StrictSchema`. Les corps ne
peuvent pas imposer auteur, source, vigilance, métriques ou dates générées.

- `ReportCreate` valide les entrées, les booléens stricts et la date non future
  selon le jour UTC. `ReportResponse` n'expose pas `reported_by`.
  `ReportCreatedResponse` décrit le résultat avec orientation fournie par un futur service.
- `AlertStatusUpdate` reçoit uniquement statut cible et commentaire non blanc.
  `AlertResponse` contient localité/syndrome nommés et `AlertMetrics`.
- `AlertHistoryResponse` est une lecture ; aucune création ni modification publique.
- `AlertSettingsUpdate` représente le PUT (trois champs requis) ;
  `AlertSettingsResponse` ajoute district, quatre périodes et date.
- `MessageCreate`, `MessageUpdate`, `PublicMessageResponse`,
  `ManagementMessageResponse` séparent les usages. PATCH distingue champ absent
  et valeur nulle : seuls `alert_id` et `source_url` peuvent être effacés.
- `PaginationParams` et `Page[T]` reprennent le format et la limite 100.

Les réponses normalisent les dates avec fuseau en UTC ; une date-heure naïve est
refusée. Les valeurs numériques statistiques restent des `Decimal` en Python/SQL
et deviennent des nombres JSON. `increase_ratio`, absent du schéma SQL mais présent
dans l'API, est calculé à la sérialisation à partir du snapshot, ou vaut null si
la référence est nulle. Aucun calcul de seuil ou de fenêtre n'est ajouté.
Les réponses avec noms de référentiels, `locality_ids` ou `is_priority` devront
être assemblées par le futur service à partir des lectures autorisées ; ces
informations ne sont pas chargées automatiquement par les schémas Pydantic.

Le contrat ne prévoit pas de PATCH de signalement, ni de POST public d'alerte ou
d'historique : aucun schéma d'écriture client n'est inventé pour ces opérations.
Les horodatages obligatoires non assortis d'un défaut dans les tableaux utilisent
`now()` à l'insertion ; `updated_at` est actualisé pour les UPDATE SQLAlchemy.
Un UPDATE SQL brut doit gérer lui-même `updated_at`. Les NaN sont refusés dans les
colonnes numériques de métriques/paramètres.

À implémenter dans les services ultérieurs : activité des référentiels, droits et
district courant, transitions pending→validated/rejected et validated→closed,
transaction état/historique, cohérence syndrome/localité/alerte des messages,
présence d'au moins une cible au moment du commit et calcul de priorité.
Pydantic exige déjà une liste de cibles non vide et sans doublons à la création.
Les noms/questions requis de `severity_answers` attendent les règles médicales
validées ; aucun protocole clinique n'a été inventé.

## Installation et configuration

L'environnement virtuel existant est réutilisable. Pour une nouvelle installation,
depuis ce répertoire :

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Ne pas écraser un `.env` existant. Renseigner `SURVEILLANCE_DATABASE_URL` au format
`postgresql+psycopg://.../vigie_ci` et `JWT_PUBLIC_KEY_PATH`. Les secrets et clés ne
doivent jamais être affichés, archivés ou versionnés. `.gitignore` exclut `.env`,
`keys/`, `*.pem`, `.venv` et les caches. La clé privée de développement reste hors dépôt.
Auth conserve sa propre clé privée : en intégration, il transmet seulement sa clé publique.

Configuration conservée : port 8002, préfixe `/api/v1`, UTC, RS256, issuer
`vigie-ci-auth`, audience `vigie-ci-api`, durée contractuelle 60 minutes, tolérance
0..30 secondes. Clé publique RSA PEM >= 2048 bits obligatoire.
`CORS_ORIGINS` est un tableau JSON d'origines explicites ; Authorization autorisé,
aucun joker. Délais DB : connexion 3 s, pool 3 s, requête 3000 ms par défaut.
Le `.env` du service est chargé indépendamment du répertoire courant ; les variables
du processus sont prioritaires. Le chemin relatif de clé est résolu depuis le service.

## Migrations et dépendances backend-1

Chaîne : `0001_service_bootstrap` → `0002_surveillance_data`.
Table de suivi indépendante : `surveillance.alembic_version_surveillance`.
La révision 0001 est inchangée. La révision 0002 n'importe pas les modèles actuels :
ses instructions SQL sont figées pour rester reproductibles.

Avant application définitive, Auth doit créer `identity.users`, `identity.districts`,
`identity.localities`, `identity.syndromes`, avec leurs PK UUID conformes au contrat.
Le rôle de migration a besoin de USAGE sur `identity`, REFERENCES sur les colonnes
`id` concernées et CREATE sur `surveillance`. Il doit posséder les objets à migrer.
Il n'a besoin d'aucun accès à `password_hash`. L'application métier future utilisera
la vue limitée `identity.user_access` et les seuls référentiels autorisés.
Le schéma `surveillance` doit déjà exister ; 0002 s'arrête si une table Auth manque.

**Base principale : attendre l'autorisation explicite du responsable avant upgrade.**
Après présence des dépendances, contrôle des droits et cette autorisation :

```powershell
.\.venv\Scripts\python.exe -m alembic current
.\.venv\Scripts\python.exe -m alembic upgrade head
```

Pour examiner le SQL sans connexion ni application :
```powershell
.\.venv\Scripts\python.exe -m alembic upgrade 0001_service_bootstrap:head --sql
```

Le downgrade suivant supprime les sept tables métier et leurs données ; il est
réservé aux tests ou à une opération explicitement approuvée après sauvegarde :
```powershell
.\.venv\Scripts\python.exe -m alembic downgrade 0001_service_bootstrap
```
Il conserve la table de version, ainsi que tous les objets Identity. Les filtres
d'autogénération excluent les objets des autres schémas. Relire toute future révision.

## Tests

Unitaires sans base :
```powershell
.\.venv\Scripts\python.exe -m pytest -m unit
```

Suite complète sur une instance PostgreSQL isolée, sans configuration de la base principale :
```powershell
.\.venv\Scripts\python.exe -m scripts.test_postgresql --pg-bin 'C:\Program Files\PostgreSQL\18\bin'
```
Ce lanceur réutilise Python, initialise un cluster temporaire SCRAM sur un port
libre, crée une base distincte `vigie_ci_m02_test`, charge `tests/identity_fixture.sql`
avec un propriétaire séparé et accorde seulement USAGE, REFERENCES(id) et les
lectures autorisées au rôle applicatif non superutilisateur. Il exécute les tests,
arrête le cluster puis supprime ses propres fichiers temporaires. Il ne lit pas `.env`.
Il nécessite l'autorisation système d'ouvrir des connexions locales et les outils
PostgreSQL `initdb`/`pg_ctl`. Ne pas utiliser ces fixtures dans une migration réelle.
Une seconde base temporaire `vigie_ci_missing_auth_test` vérifie le refus propre
de 0002 lorsque les dépendances Auth manquent, sans créer de fausses tables Identity.

Alternative : base de test indépendante déjà provisionnée, nom suffixé `_test`,
schéma Surveillance et fixtures Identity installés par son administrateur :
```powershell
$env:TEST_SURVEILLANCE_DATABASE_URL = 'postgresql+psycopg://<test_user>:<password_encoded>@localhost:<test_port>/vigie_ci_m02_test'
.\.venv\Scripts\python.exe -m pytest -m integration
Remove-Item Env:TEST_SURVEILLANCE_DATABASE_URL
```
Ces tests effectuent de vrais upgrade/downgrade et ne doivent jamais viser une base
contenant des données à conserver. Sans URL de test, les tests d'intégration sont
ignorés explicitement. SQLite n'est jamais utilisé.

Couverture : types, FK, valeurs par défaut, contraintes, doublons actifs, relations
ORM, snapshots/historique, sérialisation et entrées protégées, index, comparaison
modèles/migration, cycle upgrade/downgrade et conservation d'Identity. Les tests
de santé, CORS, configuration, erreurs et démarrage de la Mission 01 sont conservés.
Les assertions « aucun modèle »/« une seule table » ont été adaptées à la nouvelle mission.

## Serveur et prochaine mission

```powershell
.\.venv\Scripts\python.exe -m scripts.run
```

`/health` exécute SELECT 1 : 200 si PostgreSQL répond, 503 sinon. Cette sonde ne
garantit pas la présence des tables métier ou d'Identity. `/docs` et `/openapi.json`
restent disponibles ; Swagger utilise les ressources CDN FastAPI par défaut.
Erreurs `{error:{code,message,details}}`, logs UTC sans valeurs sensibles ni traces
d'exception brutes, aucune création de table au démarrage. La configuration et
la validation des clés JWT ne sont pas modifiées par cette mission.

Mission 03 : intégrer les migrations/référentiels Auth, valider les contrats,
obtenir les tokens de test et la clé publique Auth, implémenter les contrôles de
signature/claims/compte/périmètre avant toute route protégée ; définir le périmètre
des premiers endpoints et valider les règles d'orientation avant leur codage.

Proposition de journal IA (à copier dans le fichier partagé après revue) :
« 05/12/2026 UTC — Codex — Mission 02 : modèles, schémas JSON et migration
Surveillance conformément aux trois contrats. Sept tables, FK inter-schémas,
anti-doublon actif et protection de l'historique. Tests PostgreSQL isolés avec
fixtures Identity, sans migration sur vigie_ci, sans commit/push. Résultats exacts
et limites consignés dans le compte rendu de livraison. »


## Mission 04 — signalements, orientation et démonstration

Quatre opérations sont enregistrées : POST/GET `/api/v1/reports`, GET `/api/v1/reports/{id}`, GET `/api/v1/orientation/rules`. Les routes de consultation réutilisent JWT, `identity.user_access`, les périmètres SQL ASC/superviseur et la pagination. Création citoyenne ou ASC, références actives, validation stricte, transaction avec commit avant réponse 201. Champs serveur non modifiables, aucune identité du déclarant dans les réponses.

**État d'intégration :** les tests fonctionnent sur PostgreSQL isolé. Au contrôle du 5 décembre 2026, la base principale `vigie_ci` ne possède pas Identity et reste à `0001_service_bootstrap`. Aucune migration ni donnée de cette mission n'y a été appliquée. Il faut les migrations/référentiels backend-1, les droits inter-schémas, et une autorisation explicite avant d'appliquer les migrations ou le seed à cette base.

**Orientation non approuvée :** le moteur configurable est prêt et testé, mais aucune règle clinique n'est activée. La route publique publie une version `pending-validation-1` sans règles ; POST reports renvoie 503 sans insertion si le moteur ne peut classer. Voir [validation sanitaire](docs/ORIENTATION_VALIDATION.md) et [exemples frontend](docs/FRONTEND_REPORTS.md). P-O2 n'est pas déclaré achevé. Les règles fictives ne sont utilisées que dans les tests automatisés. `ORIENTATION_RULES_PATH` peut pointer vers un fichier approuvé ; redémarrer après modification. Aucun appel Internet au runtime.

### Tests sous PowerShell

Depuis `services/surveillance/`, réutiliser `.venv` :

```powershell
.\.venv\Scripts\python.exe -m pytest tests/unit -q
.\.venv\Scripts\python.exe -m scripts.test_postgresql --junitxml mission04-tests.xml
```

Le lanceur crée son propre cluster PostgreSQL temporaire et ses fixtures Identity exclusivement de test, exécute tous les tests et nettoie le cluster. Il ne lit pas `.env` et ne contacte pas `vigie_ci`. Le rôle applicatif ne peut ni écrire Identity ni lire `password_hash`.

### Migration ultérieure, après dépendances et autorisation

Depuis `services/surveillance/`, avec la configuration locale existante :

```powershell
.\.venv\Scripts\python.exe -m alembic current
.\.venv\Scripts\python.exe -m alembic upgrade head
```

Mission 04 n'ajoute ni ne modifie de migration. Les sept tables de Mission 02 restent la cible. Identity doit fournir `users`, `districts`, `localities`, `syndromes`, la vue `user_access`, les privilèges USAGE/SELECT des référentiels/vue et REFERENCES(id) nécessaires. Ne pas copier `tests/identity_fixture.sql` en production.

### Données fictives P-O8

Le seed utilise les référentiels existants, sans écriture Identity. Il sélectionne huit localités actives de façon déterministe en donnant priorité au foyer puis aux ASC de démo explicitement fournis ; quatre syndromes obligatoires. Défaut : 400 lignes, graine 42, date UTC du jour, dates d'enregistrement de J-45 à J-1 inclus, apparition des symptômes antérieure ou égale à l'enregistrement. Minimum 300. Le couple par défaut est Bouaké/acute_diarrhea ; si Bouaké est absent ou ambigu, préciser son UUID. Les niveaux de vigilance du dataset sont des valeurs synthétiques de démonstration, **pas des orientations médicales** ; réponses de gravité vides, pas de fausse règle clinique. Ne pas mêler ce dataset à de vraies données sanitaires.

Lecture seule par défaut, avec validation des conflits existants :

```powershell
.\.venv\Scripts\python.exe -m scripts.seed_reports --dry-run --seed 42 --as-of 2026-12-05 --count 400
```

Insertion uniquement dans une base de démonstration identifiée et après autorisation :

```powershell
.\.venv\Scripts\python.exe -m scripts.seed_reports --apply --seed 42 --as-of 2026-12-05 --count 400
```

Options : `--outbreak-locality-id <UUID>` ; `--outbreak-syndrome acute_diarrhea` ; `--demo-asc-id <UUID-fictif>` répétable. Sans ASC de démo explicitement identifié, toutes les lignes sont citoyennes ; le script ne choisit jamais arbitrairement des comptes existants. Le propriétaire doit certifier que les comptes passés sont fictifs.

Les UUID de seed sont fixes par position, dans un namespace réservé au dataset de démonstration. Relancer avec les mêmes paramètres/référentiels n'insère rien. Un changement incompatible de graine/date/référentiel ou une réduction de taille est refusé : utiliser une autre base dédiée, jamais une suppression automatique. L'augmentation compatible peut ajouter des lignes de fond. Une insertion prend un verrou de table `SHARE ROW EXCLUSIVE` pour sérialiser les seeds/écritures concurrentes pendant la vérification ; transaction atomique. Le dry-run ne réserve pas les données : une insertion refait les contrôles. Des lignes étrangères au seed dans le couple/fenêtre provoquent un refus afin de ne pas fausser les effectifs annoncés. Les autres données existantes restent intactes.

Le foyer garantit les cinq effectifs `3,5,4,4,18`, moyenne de référence 4, récent 18, seuil attendu 8 pour w=7,k=2,m=5. Le fond n'utilise jamais le couple du foyer. Aucune alerte ni état de détection n'est créé. La synthèse du seed concerne le jeu généré ; elle ne représente pas nécessairement tous les signalements de la base.

### Mission 05

Brancher une réévaluation après le commit de `create_report` (point repéré dans le code), avec rattrapage en cas d'échec ; implémenter ensuite le moteur statistique officiel, son état anti-doublon/verrouillage, les snapshots historiques, le changement de jour UTC, les paramètres et la réévaluation manuelle. Le seed prépare les entrées uniquement : aucune détection statistique n'est simulée.

### Références et limites

Les trois contrats de l'archive locale `VIGIE_CI_Contrats_Techniques.zip` ont été relus intégralement. Aucun cahier des charges officiel distinct n'a été retrouvé dans les emplacements locaux inspectés ; les clauses fournies par l'utilisateur et les contrats ont servi de référence. Leurs questions médicales restent explicitement à valider. Les contraintes non nulles du modèle et la réponse 201 avec orientation ne permettent pas une création « sans classification » conforme : 503 sans écriture a donc été retenu en attendant validation, sans changer les contrats communs. Pas de dashboard, moteur statistique, endpoint d'administration clinique ni idempotence des soumissions réelles ajoutés.


## Mission 05 — moteur statistique et alertes

Implémentation indépendante de l'orientation clinique : `app/services/detection.py`, gestion des décisions dans `alerts.py`, thread de rattrapage dans `detection_runner.py`. Sept opérations REST superviseur : GET liste/détail/historique, PATCH statut, POST évaluation, GET/PUT paramètres. Voir [contrat frontend](docs/FRONTEND_ALERTS.md) et [stratégie finale](docs/DEMO_FINALE.md).

### Formule, fenêtres et snapshots

Pour J UTC et w=7 par défaut : récent `[J-w,J)`, historique `[J-5w,J-w)`, sur `created_at`. Deux COUNT(*) dans une même requête par couple ; les personnes symptomatiques ne sont pas sommées. Moyenne = historique/4, seuil = max(minimum, multiplicateur × moyenne), déclenchement si récent >= seuil. Decimal exact avant comparaison ; les jours vides font partie des quatre fenêtres. Valeurs par défaut 7/4/2/5 ; bornes contractuelles conservées.

Chaque nouvelle alerte reçoit un snapshot et un événement initial sans auteur humain. Les triggers PostgreSQL existants protègent snapshots/historique ; aucune migration modifiée ou ajoutée. Les noms viennent des référentiels, les métriques historiques ne sont pas recalculées depuis les paramètres courants.

**Incohérence de précision identifiée :** le contrat API demande un seuil exact stocké, mais NUMERIC(14,4) ne peut pas toujours stocker le produit d'une moyenne en quarts et d'un multiplicateur à trois décimales. Exemple : historique 9, moyenne 2,25, multiplicateur 1,333 => 2,99925, stocké 2,9993. La comparaison utilise 2,99925 ; la réponse JSON reconstitue ce seuil exact depuis les deux valeurs historiques immuables. La colonne SQL seule reste arrondie conformément au schéma existant. Une évolution commune de précision reste à discuter ; les contrats et migrations ne sont pas changés unilatéralement. Les limites de capacité NUMERIC/INTEGER restent celles du contrat ; un dépassement en base provoque rollback/503, pas de snapshot tronqué volontairement.

### Épisodes, transactions et concurrence

Un verrou consultatif PostgreSQL de transaction par district sérialise évaluations, paramètres et décisions du même district. Chaque ligne alert_detection_state est en outre verrouillée FOR UPDATE ; l'index unique partiel uq_alerts_active_pair reste la dernière protection. Ordre stable des couples. Paramètres et changements de statut empruntent le même verrou, évitant des mises à jour fondées sur des paramètres périmés.

Une alerte se crée seulement pour un franchissement sous→au-dessus, sans alerte active. Le moteur mémorise l'état même après rejet/clôture. Un retour sous le seuil réarme ; il ne clôture aucune alerte. Les couples ayant un état mais aucun signalement récent sont réévalués. Les couples sans signalement ni état sont implicitement sous le seuil et ne nécessitent pas de ligne. Les référentiels désactivés restent utilisables pour analyser leurs signalements historiques.

Transitions autorisées : pending→validated/rejected, validated→closed. Commentaire non blanc et auteur JWT ; transaction commune avec historique. Transition devenue impossible : 409. Détection initiale et événement initial sont également atomiques. PUT paramètres et réévaluation sont atomiques ; aucune justification précédente n'est modifiée. GET paramètres matérialise les défauts à la première lecture (updated_by null).

### Activation et rattrapage

`DETECTION_AUTO_ENABLED=false` par défaut : garde de déploiement pour ne pas lancer d'écritures sur vigie_ci sans autorisation. Après fourniture d'Identity, migrations et autorisation d'exploitation, activer `true` et redémarrer. Le thread démarre avec le lifespan FastAPI, évalue au démarrage, puis toutes les `DETECTION_POLL_SECONDS` (60 s par défaut, 1..300). Cela couvre le changement de jour UTC et le rattrapage d'un échec ; un signalement committé réveille immédiatement le thread. Les évaluations manuelles et PUT paramètres fonctionnent indépendamment du thread. Sans activation, les déclenchements automatiques sont désactivés, explicitement.

La notification de signalement intervient après commit : son échec est journalisé sans secret, la réponse reste 201 et le passage périodique/restart rattrape les lignes persistées. Aucun doublon de signalement n'est créé par le moteur. La boucle effectue un passage complet, sans file volatile obligatoire ; une panne de processus ne perd donc pas les données à réexaminer. Les dépendances absentes provoquent un journal générique et une nouvelle tentative, jamais une création de tables. Arrêt : réveil, attente de la transaction en cours et jointure du thread avant disposal du pool. Les requêtes/attentes DB ont les délais existants ; le délai d'arrêt total dépend du nombre de couples du district en cours.

Une instance de thread par processus, plusieurs workers possibles grâce aux verrous DB ; éviter néanmoins de multiplier les workers au sprint. Les traitements d'un district sont atomiques et peuvent attendre jusqu'au timeout SQL si une autre transaction le verrouille ; erreur 503/rattrapage plutôt qu'accès concurrent incontrôlé.

### Tests et intégration

```powershell
.\.venv\Scripts\python.exe -m pytest tests/unit -q
.\.venv\Scripts\python.exe -m scripts.test_postgresql --junitxml mission05-tests.xml
```

Les tests incluent le dataset généré, fenêtres/bornes/égalité/historique nul, réarmement, décisions concurrentes, transactions historiques, snapshots immuables, paramètres, JWT/périmètres, thread, rattrapage et dates 5/12 et 12/12. Le cluster PostgreSQL est temporaire ; les nettoyages de tests n'opèrent jamais sur vigie_ci. Aucun SQLite, aucune dépendance ajoutée.

Au contrôle de cette mission, vigie_ci reste en 0001, sans Identity. Aucune migration/insertion principale réalisée. Après autorisation et dépendances backend-1, `python -m alembic upgrade head` reste la commande de migration vers 0002. Aucun changement des règles d'orientation en attente. Mission 06 : brancher dashboard/visualisations sur les métriques et périmètres existants, puis prévention selon la mission suivante, sans confondre alertes statistiques et diagnostic.

## Mission 08 — orientation sanitaire P-O2

Le [dossier pour le référent sanitaire](docs/ORIENTATION_RULES_PROPOSAL.md) contient les sources vérifiées, questions par syndrome/population, règles proposées, limites et procédure d'activation. Le [JSON candidat](docs/proposals/orientation.candidate.json) est séparé et `pending_validation` : aucune approbation clinique, aucune activation normale. Les niveaux faible/modéré restent sans règle clinique justifiée ; aucun classement faible implicite.

Le moteur refuse les configurations incohérentes (clés, codes, niveaux, priorités, périmètres, booléens et priorités masquant un niveau supérieur). Les descriptions publiques incluent les conditions exactes, dans l'ordre exécuté, sans ajouter de champ API. Les scénarios `demo_only`, JWT RS256, dashboard/prévention et référentiels des Missions 06–07 sont conservés.

La traçabilité `orientation_version` est **proposée, non déployée** : exemple nullable sans backfill dans `docs/proposals/0003_orientation_version.py.example`, hors historique Alembic. Les modèles et réponses courants sont inchangés ; les scripts de démo vérifiant exactement 0002 restent compatibles. Aucune migration nécessaire pour intégrer Mission 08 ; ne pas appliquer cet exemple sur les bases existantes sans accord. Les informations d'état DB des anciennes sections sont historiques : elles ne décrivent pas l'intégration Auth actuelle annoncée par l'équipe.

Depuis le dossier du microservice, avec le venv existant :

```powershell
.\.venv\Scripts\python.exe -m pytest tests/unit/test_orientation.py tests/unit/test_orientation_contract.py tests/unit/test_orientation_demo.py -q
.\.venv\Scripts\python.exe -m scripts.test_postgresql --junitxml mission08-tests.xml
```

Le second lanceur crée son propre cluster PostgreSQL temporaire, applique les fixtures Identity uniquement dans ses bases suffixées `_test`, exécute toute la suite puis arrête/nettoie ce cluster. Il ne cible ni `vigie_ci`, ni `vigie_ci_dev`, ni `vigie_ci_demo`. Aucun SQLite. Les tests démontrent la logique logicielle et les contrats HTTP, pas la validité clinique ni une recette du frontend réel.

P-O2 : infrastructure et démonstration technique disponibles ; parcours clinique complet encore soumis à validation sanitaire, résolution des limites d'âge/données manquantes et recette humaine. Le cahier officiel intégral doit être fourni pour confirmer la conformité finale ; seule sa clause P-O2 reproduite dans la demande était disponible.


## Intégration Flutter ASC — audit de compatibilité

Documents intégrés le 6 décembre 2026, à partir de l’audit du 5 décembre :

- [Matrice de compatibilité et priorités P0–P3](docs/FRONTEND_ASC_COMPATIBILITY.md).
- [Guide d’intégration : formats JSON, réseau et commandes PowerShell](docs/FRONTEND_ASC_INTEGRATION.md).
- [Réponse technique prête à transmettre au développeur Flutter](docs/REPONSE_DEVELOPPEUR_FLUTTER_ASC.md).
- [OpenAPI capturé lors de l’audit](docs/SURVEILLANCE_OPENAPI_ASC_AUDIT.json) et [résultats des 238 tests unitaires exécutés](docs/FRONTEND_ASC_AUDIT_TESTS.xml).

Les observations réseau, CORS et le mode `demo_only` décrivent le processus observé lors de l’audit ; les confirmer avant la recette. Le fichier normal reste en attente de validation clinique. Les documents ne remplacent pas les contrats communs et n’autorisent aucune migration, ouverture des droits superviseur ou activation clinique.

Adaptations minimales côté Flutter : pagination de reports, filtres contractuels, UUID réels, six tranches d’âge, valeur `unspecified`, erreurs communes et activité de la localité. Aucun statut de traitement des signalements, indice sur 100 ou endpoint de carte sanitaire n’est ajouté. La cloche ASC utilise les messages de prévention prioritaires. Préserver le jeu P-O8 (au moins 300 fictifs, 45 jours, 8 localités et un foyer).

## Diagnostic Render / Neon

Voir [le diagnostic sécurisé et les commandes de vérification](docs/RENDER_NEON_DIAGNOSTICS.md). Le mode `--diagnose-db` de `scripts.run_orientation_demo` contrôle la connexion et les dépendances en lecture seule, puis sort sans serveur, détection ni migration. Il conserve les garde-fous cloud et TLS `verify-full`. Les erreurs indiquent l'étape, une catégorie et SQLSTATE, sans exception brute ou secret. Les chemins relatifs de CA sont résolus depuis le dossier du service ; `sslrootcert=system` reste inchangé.

`DB_CONNECT_TIMEOUT` (3 s par défaut) est le délai transmis au pilote et remplace le `connect_timeout` éventuellement présent dans l'URL. Le rapport distingue les causes reproduites localement de celles qui restent à confirmer sur Render ; aucun secret ni réglage de déploiement n'a été modifié automatiquement.
