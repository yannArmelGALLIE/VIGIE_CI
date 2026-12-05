# VIGIE CI — Contrat de données

**Version 1.0 — proposition à valider en équipe — 5 décembre 2026**

Source métier : cahier des charges ADUTI 2026, sujet 1, sections 2 et 3 (P-O1 à P-O8). Ce document spécifie une architecture proposée, non un schéma déjà déployé. Python, FastAPI et PostgreSQL sont les choix confirmés. Les autres décisions doivent être validées avec l'équipe.

## 1. Architecture et conventions

- PostgreSQL, base `vigie_ci`, schémas `identity` (Auth) et `surveillance` (Surveillance). Instance partagée pour le sprint ; chaque service possède ses tables et écrit uniquement dans son schéma.
- SQLAlchemy 2 synchrone, Psycopg 3, Alembic. UUID générés côté serveur (`uuid4` ou `gen_random_uuid()`), dates `DATE`, horodatages `TIMESTAMPTZ` en UTC, chaînes UTF-8. Noms anglais, pluriel pour les tables, `snake_case` pour les champs.
- `NOT NULL` par défaut dans les tableaux ci-dessous ; les champs indiqués `NULL` sont facultatifs. Les clés étrangères utilisent UUID et `ON DELETE RESTRICT` par défaut. Désactiver les référentiels plutôt que les supprimer.
- Les coordonnées optionnelles décrivent le centre d'une localité, jamais un individu. Aucun nom, téléphone, adresse précise ni donnée personnelle réelle dans les signalements ou les données de démonstration.

## 2. Schéma `identity` — propriétaire : Auth

| Table | Colonnes et contraintes |
|---|---|
| `districts` | `id UUID PK`, `name VARCHAR(150) UNIQUE`, `is_active BOOLEAN DEFAULT TRUE` |
| `localities` | `id UUID PK`, `district_id UUID FK districts`, `name VARCHAR(150)`, `latitude DOUBLE PRECISION NULL`, `longitude DOUBLE PRECISION NULL`, `is_active BOOLEAN DEFAULT TRUE`, UNIQUE (`district_id`, `name`) |
| `syndromes` | `id UUID PK`, `code VARCHAR(50) UNIQUE`, `name VARCHAR(150)`, `description TEXT NULL`, `is_active BOOLEAN DEFAULT TRUE` |
| `users` | `id UUID PK`, `username VARCHAR(100) UNIQUE`, `full_name VARCHAR(150)`, `password_hash TEXT`, `role VARCHAR(20)`, `district_id UUID FK districts NULL`, `locality_id UUID FK localities NULL`, `is_active BOOLEAN DEFAULT TRUE`, `created_at TIMESTAMPTZ`, `updated_at TIMESTAMPTZ` |

Règles : ASC = district et localité obligatoires et cohérents ; superviseur = district obligatoire, localité nulle ; admin = district et localité nuls. Vérifier la cohérence à l'écriture. Les comptes de démo sont fictifs. Les syndromes initiaux portent les codes stables `fever_rash` (Fièvre avec éruption), `fever_cough` (Fièvre et toux), `acute_diarrhea` (Diarrhée aiguë), `fever_only` (Fièvre seule). Les identifiants des référentiels sont créés par le seed Auth ; le seed Surveillance les retrouve par code ou nom et non par UUID improvisés.

## 3. Schéma `surveillance` — propriétaire : Surveillance

### 3.1 `reports` — P-O1 / P-O2

| Colonne | Type / contrainte |
|---|---|
| `id` | UUID PK |
| `syndrome_id` | UUID FK identity.syndromes |
| `locality_id` | UUID FK identity.localities |
| `onset_date` | DATE, pas dans le futur (validation applicative) |
| `age_group` | VARCHAR(20), enum ci-dessous |
| `sex` | VARCHAR(20), enum ci-dessous |
| `household_count` | INTEGER CHECK >= 1 |
| `severity_answers` | JSONB, réponses booléennes selon règles validées |
| `vigilance_level` | VARCHAR(20), calculé côté serveur |
| `source` | VARCHAR(20), `citizen` ou `asc` |
| `reported_by` | UUID FK identity.users NULL ; nul pour citoyen, requis pour ASC |
| `created_at` | TIMESTAMPTZ DEFAULT now() |

`household_count` inclut la personne signalée. Un enregistrement = un signalement, indépendamment du nombre de personnes déclaré. Les doublons potentiels ne peuvent pas être identifiés avec certitude sans données personnelles.

### 3.2 `alerts` — P-O4 / P-O5

| Colonne | Type / contrainte |
|---|---|
| `id` | UUID PK |
| `locality_id`, `syndrome_id` | UUID FK identity.localities / identity.syndromes |
| `status` | VARCHAR(20) DEFAULT 'pending' |
| `recent_count`, `reference_count` | INTEGER CHECK >= 0 |
| `reference_average`, `threshold` | NUMERIC(14,4) CHECK >= 0 |
| `multiplier_used` | NUMERIC(8,3) CHECK > 0 |
| `minimum_used`, `window_days_used`, `reference_periods_used` | INTEGER CHECK > 0 |
| `recent_start_date`, `recent_end_date` | DATE, bornes inclusives |
| `reference_start_date`, `reference_end_date` | DATE, bornes inclusives |
| `detected_at`, `updated_at` | TIMESTAMPTZ |
| `closed_at` | TIMESTAMPTZ NULL |

Conserver le snapshot de déclenchement sans l'écraser lors d'une réévaluation. Utiliser un index unique partiel sur (`locality_id`, `syndrome_id`) WHERE `status IN ('pending','validated')`.

### 3.3 `alert_history`

`id UUID PK`, `alert_id UUID FK alerts`, `previous_status VARCHAR(20) NULL` (nul pour création), `new_status VARCHAR(20)`, `comment TEXT`, `changed_by UUID FK identity.users NULL` (nul pour création automatique), `created_at TIMESTAMPTZ DEFAULT now()`. Historique append-only ; commentaire non vide obligatoire pour toute décision humaine. Changement de statut et écriture de l'historique dans une transaction.

### 3.4 `alert_settings`

`id UUID PK`, `district_id UUID UNIQUE FK identity.districts`, `window_days INTEGER DEFAULT 7 CHECK BETWEEN 1 AND 9`, `reference_periods INTEGER DEFAULT 4 CHECK = 4`, `multiplier NUMERIC(8,3) DEFAULT 2 CHECK > 0`, `minimum_reports INTEGER DEFAULT 5 CHECK >= 1`, `updated_by UUID FK identity.users NULL`, `updated_at TIMESTAMPTZ`. La borne 9 proposée garde les cinq fenêtres dans 45 jours de démo ; à valider ou élargir si l'historique le permet.

### 3.5 `alert_detection_state` — état technique anti-doublon (ajout proposé)

`locality_id UUID FK identity.localities`, `syndrome_id UUID FK identity.syndromes`, `above_threshold BOOLEAN DEFAULT FALSE`, `last_evaluated_at TIMESTAMPTZ`, PK (`locality_id`, `syndrome_id`). Sert à mémoriser le franchissement, même après rejet/clôture. Évaluer et verrouiller la ligne dans une transaction ; absence d'état = sous le seuil. Un épisode ne redémarre qu'après retour sous le seuil puis nouveau franchissement, s'il n'existe pas d'alerte active. Les modifications de paramètres déclenchent aussi une évaluation. Le retour sous le seuil ne clôture jamais automatiquement une alerte validée.

### 3.6 `prevention_messages` et `message_localities` — P-O6

`prevention_messages` : `id UUID PK`, `title VARCHAR(200)`, `content TEXT`, `syndrome_id UUID FK identity.syndromes`, `alert_id UUID FK alerts NULL`, `source_url TEXT NULL`, `published_by UUID FK identity.users NULL` (requis à la publication), `created_by UUID FK identity.users`, `status VARCHAR(20) DEFAULT 'draft'`, `published_at TIMESTAMPTZ NULL`, `created_at TIMESTAMPTZ`, `updated_at TIMESTAMPTZ`.

`message_localities` : `message_id UUID FK prevention_messages`, `locality_id UUID FK identity.localities`, PK (`message_id`, `locality_id`). Au moins une localité par message ; toutes appartiennent au district du superviseur. Si `alert_id` est renseigné, vérifier syndrome, district et présence de sa localité dans les cibles. Un message lié à une alerte validée est prioritaire dans la localité de cette alerte. Les messages publiés associés à une alerte clôturée restent consultables sans priorité.

## 4. Valeurs partagées

| Champ | Valeurs JSON / SQL |
|---|---|
| role | `asc`, `supervisor`, `admin` |
| source | `citizen`, `asc` |
| sex | `male`, `female`, `unspecified` |
| age_group | `0-4`, `5-14`, `15-24`, `25-44`, `45-64`, `65+` |
| vigilance_level | `low`, `moderate`, `high` |
| alert.status | `pending`, `validated`, `rejected`, `closed` |
| message.status | `draft`, `published`, `archived` |

Contraindre ces valeurs dans PostgreSQL (CHECK) et Pydantic (enum). Les libellés français sont présentés par le frontend.

## 5. Accès, migrations, index et seed

- Comptes PostgreSQL distincts : Auth écrit `identity` ; Surveillance écrit `surveillance`, lit les référentiels et une vue `identity.user_access` (id, role, district_id, locality_id, is_active), jamais `password_hash`. Accorder aux rôles de migration les droits REFERENCES nécessaires aux FK inter-schémas, sans accès en lecture aux secrets. Restreindre CREATE et accès publics non nécessaires ; ne pas utiliser de superutilisateur au runtime.
- Une configuration Alembic par service, `version_table_schema` correspondant, filtre de schéma pour autogenerate ; les migrations Surveillance dépendent de la création préalable des tables Identity. Utiliser des rôles de migration dédiés si possible.
- Ordre : créer DB/schémas/rôles → migrations Auth → migrations Surveillance → seed Auth → seed Surveillance. Chaque service ne modifie que ses tables. Aucune génération de schéma automatique au démarrage en production.
- Index : `reports(locality_id, syndrome_id, created_at)`, `reports(created_at)`, `alerts(locality_id, status)`, `alert_history(alert_id, created_at)`, `message_localities(locality_id, message_id)`. Utiliser des bornes temporelles UTC semi-ouvertes dans les requêtes.
- Seed reproductible : au moins 300 signalements fictifs sur 45 jours et au moins 8 localités, foyer injecté sur J-7 à J-1, alerte vérifiée avec les paramètres officiels. Proposer 320 signalements de fond + foyer de 18 dans un couple dont la référence totalise 16. Utiliser une graine aléatoire fixe et `--as-of YYYY-MM-DD` ; le script ne doit jamais effacer des données hors jeu de démo. Préparer un district de démonstration contenant plusieurs localités pour les filtres du superviseur ; cohérence des rattachements à valider. Relancer le seed dans une base de démo dédiée ou avec IDs déterministes. Recalculer les alertes après seed.

## 6. Décisions ouvertes

Choix `created_at` pour le moteur et les graphiques (non imposé explicitement par le sujet), généralisation à quatre fenêtres de référence de même durée, plafonnement de fenêtre, mécanisme anti-doublon, référentiels exacts et règles d'orientation documentées à valider. L'application ne pose aucun diagnostic et ne recommande aucun médicament. Voir les deux autres contrats pour les API, l'authentification et les tests.
