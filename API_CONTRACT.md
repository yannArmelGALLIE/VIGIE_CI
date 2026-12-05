# VIGIE CI — Contrat REST et règles métier

**Version 1.0 — proposition à valider — 5 décembre 2026**

Référence : cahier des charges ADUTI 2026, sujet 1, P-O1 à P-O8, sections 2 et 3. Voir `DATABASE_SCHEMA.md` et `AUTH_CONTRACT.md` pour les conventions de stockage et de sécurité. Les API décrites ne sont pas encore implémentées. Tous les exemples de données sont fictifs.

## 1. Conventions d'échange

- Auth : `http://localhost:8001` ; Surveillance : `http://localhost:8002` ; frontend proposé : `http://localhost:3000` ; PostgreSQL : 5432.
- Préfixe `/api/v1`, JSON, UUID sous forme de chaînes, dates ISO 8601 (`YYYY-MM-DD`), timestamps UTC (`YYYY-MM-DDTHH:mm:ssZ`). `/health` (200 si prêt ; 503 sinon), `/docs`, `/openapi.json` sur chaque service, sans préfixe. CORS configurable.
- Listes paginées : `page=1`, `page_size=20` (max. 100). Ordre stable (`created_at DESC, id DESC` lorsque pertinent). Les référentiels et agrégats bornés peuvent être renvoyés en tableaux JSON non paginés.
- Corps Pydantic stricts sur les champs autorisés (interdire les champs supplémentaires). Contrôler les références, bornes et permissions côté serveur. Les IDs des exemples sont des UUID fictifs.

## 2. Endpoints Auth

Toutes les routes du tableau sont préfixées par `/api/v1`. A = admin ; P = public ; U = authentifié. Les GET publics de référentiels ne retournent que les entrées actives ; `include_inactive=true` réservé à l'admin.

| Méthode | Route | Accès | Résultat |
|---|---|---|---|
| POST | `/auth/login` | P | 200, token + profil (voir AUTH_CONTRACT) |
| GET | `/auth/me` | U | 200, profil actuel |
| GET | `/users` | A | 200, liste paginée |
| POST | `/users` | A | 201, compte sans hash |
| PATCH | `/users/{id}` | A | 200, compte modifié |
| GET | `/districts` | P | 200, tableau |
| POST | `/districts` | A | 201, district |
| PATCH | `/districts/{id}` | A | 200, district |
| GET | `/localities` | P | 200, tableau, filtre `district_id` |
| POST | `/localities` | A | 201, localité |
| PATCH | `/localities/{id}` | A | 200, localité |
| GET | `/syndromes` | P | 200, tableau |
| POST | `/syndromes` | A | 201, syndrome |
| PATCH | `/syndromes/{id}` | A | 200, syndrome |

Création user : `username`, `full_name`, `password`, `role`, `district_id`, `locality_id`, `is_active` (optionnel, défaut true). PATCH : mêmes champs facultatifs ; `password` si changement. Réponse user : mêmes champs hors password + `id`, `created_at`, `updated_at`. Référentiels : champs définis dans DATABASE_SCHEMA, sans `id` à la création ; PATCH partiel. Les suppressions passent par `is_active=false`. Aucun compte réel pour le seed.

## 3. Endpoints Surveillance

ASC = agent de santé communautaire ; SUP = superviseur ; P = public. Périmètres géographiques imposés par AUTH_CONTRACT. Routes précédées de `/api/v1`.

| Méthode | Route | Accès | Résultat |
|---|---|---|---|
| POST | `/reports` | P / ASC | 201, signalement + orientation |
| GET | `/reports` | ASC / SUP | 200, liste paginée |
| GET | `/reports/{id}` | ASC / SUP | 200, détails |
| GET | `/orientation/rules` | P | 200, règles et questions |
| GET | `/dashboard/summary` | SUP | 200, KPI |
| GET | `/dashboard/timeseries` | SUP | 200, série quotidienne |
| GET | `/dashboard/localities` | SUP | 200, répartition par localité |
| GET | `/dashboard/syndromes` | SUP | 200, répartition par syndrome |
| GET | `/alerts` | SUP | 200, liste paginée |
| GET | `/alerts/{id}` | SUP | 200, détail + justification |
| PATCH | `/alerts/{id}/status` | SUP | 200, détail mis à jour |
| GET | `/alerts/{id}/history` | SUP | 200, historique paginé |
| POST | `/alerts/evaluate` | SUP | 200, bilan de réévaluation du district |
| GET | `/alert-settings` | SUP | 200, paramètres du district |
| PUT | `/alert-settings` | SUP | 200, paramètres remplacés |
| GET | `/prevention/messages` | P | 200, messages publiés, localité obligatoire |
| GET | `/management/messages` | SUP | 200, liste paginée |
| POST | `/management/messages` | SUP | 201, message |
| PATCH | `/management/messages/{id}` | SUP | 200, message mis à jour |

Bonus, uniquement après validation des obligations : `GET /map/localities` (SUP, données agrégées), `GET /exports/weekly` (SUP, CSV), `POST /assistant/chat` (P, réponse limitée aux contenus validés avec source et refus hors périmètre). Ne pas promettre ces routes avant implémentation.

## 4. P-O1/P-O2 — signalement et orientation

`POST /api/v1/reports` :

```json
{
  "syndrome_id": "33333333-3333-4333-8333-333333333333",
  "locality_id": "44444444-4444-4444-8444-444444444444",
  "onset_date": "2026-12-04",
  "age_group": "25-44",
  "sex": "male",
  "household_count": 3,
  "severity_answers": {"difficulty_breathing": true}
}
```

Le champ de gravité est illustratif, pas un protocole clinique validé. Ne pas implémenter une orientation médicale inventée. Fixer avant codage les questions complètes, les règles de priorité et les consignes pour les trois niveaux, à partir de références sanitaires fiables et vérifiées. Le serveur impose `source`, `reported_by`, `created_at` et calcule la vigilance ; interdit de les fournir dans le corps. Vérifier localité/syndrome actifs, date non future, enums, nombre entier >=1, réponses requises.

201 :

```json
{
  "id": "55555555-5555-4555-8555-555555555555",
  "source": "citizen",
  "vigilance_level": "high",
  "orientation": {
    "message": "Rendez-vous sans attendre au centre de santé le plus proche ou appelez les secours.",
    "disclaimer": "Cet outil ne pose pas de diagnostic."
  },
  "created_at": "2026-12-05T10:30:00Z"
}
```

`GET /orientation/rules` : objet `{version, source_urls, questions, levels, rules, disclaimer}`. `questions` : tableau `{key, label, syndrome_codes}` ; `levels` : tableau `{code, label, message}` ; `rules` : tableau d'objets `{priority, description, level}`. Le moteur et l'affichage s'appuient sur la même version. Les trois niveaux sont `low`, `moderate`, `high`. Jamais de diagnostic ou de médicament. Les règles exactes et leurs sources restent à valider.

`GET /reports` et `GET /reports/{id}` : enregistrements avec `id`, `syndrome_id`, `locality_id`, `onset_date`, `age_group`, `sex`, `household_count`, `severity_answers`, `vigilance_level`, `source`, `created_at` ; pas de données identifiantes du déclarant. Liste filtrable par `locality_id`, `syndrome_id`, `start_date`, `end_date`, `vigilance_level`, `source`. Un signalement du jour apparaît immédiatement après succès de la transaction, même si le calcul d'alerte exclut le jour courant.

## 5. P-O3 — tableau de bord

Filtres communs : `locality_id`, `syndrome_id`, `start_date`, `end_date` (optionnels, dates inclusives). Période par défaut : J-29 à J, soit 30 jours calendaires. Dates fondées sur `created_at` en UTC (choix proposé). Filtrer côté serveur par district puis filtres. `start_date <= end_date`, limiter la plage à 366 jours pour le prototype. Les jours sans signalement sont retournés avec zéro. Les localités sont triées par nombre de signalements décroissant, puis nom. Les KPI d'alertes représentent les alertes actuellement en attente/validées dans le périmètre localité/syndrome ; ils ne suivent pas les dates des signalements. Documenter cette distinction côté UI.

Exemple `GET /dashboard/summary` :

```json
{
  "total_reports": 342,
  "total_symptomatic_people_reported": 410,
  "localities_count": 8,
  "pending_alerts": 3,
  "validated_alerts": 2,
  "high_vigilance_reports": 18
}
```

`localities_count` = nombre de localités distinctes ayant des signalements filtrés ; le nombre de personnes déclaré n'est pas un nombre de patients uniques.

Autres réponses :

| Route | Structure de chaque élément du tableau retourné |
|---|---|
| `/dashboard/timeseries` | `{date, reports_count}` ; ordre chronologique |
| `/dashboard/localities` | `{locality_id, name, reports_count, symptomatic_people_reported}` |
| `/dashboard/syndromes` | `{syndrome_id, code, name, reports_count}` |

## 6. P-O4 — moteur de détection

Pour chaque couple (localité, syndrome), au jour J (UTC), fenêtre w=7, multiplicateur k=2, minimum m=5, quatre fenêtres de référence :

- Récent : J-w à J-1 inclus ; référence : J-5w à J-w-1 inclus. En SQL, utiliser les intervalles `[J-w, J)` et `[J-5w, J-w)` avec timestamps UTC.
- `recent_count` et `reference_count` = COUNT(*) des signalements, pas SUM(household_count).
- `reference_average = reference_count / 4` ; `threshold = max(m, k * reference_average)` ; déclencher si `recent_count >= threshold`. Ne pas arrondir avant comparaison ; seuil exact stocké, ratio nul (`null`) si moyenne nulle.
- Exemple : référence 16 sur 28 jours, récent 18 sur 7 jours, moyenne 4, seuil 8, ratio 4.5. Une alerte statistique n'est pas une confirmation d'épidémie.
- Évaluer au démarrage, après un signalement, après modification des paramètres et au changement de jour UTC. Pour le sprint, ordonnanceur local avec une seule instance exécutante (ou verrou DB), rattrapage au redémarrage. Aucune dépendance Internet. L'évaluation manuelle est complémentaire et limitée au district du superviseur.
- Utiliser une transaction et l'état `alert_detection_state` pour éviter les épisodes répétés et les courses concurrentes ; verrouiller par couple. Après clôture/rejet, un nouveau franchissement nécessite un retour sous le seuil, puis une nouvelle hausse. Conserver les valeurs du déclenchement, même si les paramètres changent. En cas d'erreur, journaliser sans données sensibles et prévoir une réévaluation.

`GET /alerts` : filtres `status`, `locality_id`, `syndrome_id`, `start_date`, `end_date` (date de détection). `GET /alerts/{id}` :

```json
{
  "id": "66666666-6666-4666-8666-666666666666",
  "locality": {"id":"44444444-4444-4444-8444-444444444444","name":"Bouaké"},
  "syndrome": {"id":"33333333-3333-4333-8333-333333333333","name":"Diarrhée aiguë"},
  "status": "pending",
  "metrics": {
    "recent_count": 18,
    "reference_count": 16,
    "reference_average": 4.0,
    "multiplier": 2.0,
    "minimum_reports": 5,
    "threshold": 8.0,
    "window_days": 7,
    "reference_periods": 4,
    "recent_start_date": "2026-11-28",
    "recent_end_date": "2026-12-04",
    "reference_start_date": "2026-10-31",
    "reference_end_date": "2026-11-27",
    "increase_ratio": 4.5
  },
  "detected_at": "2026-12-05T10:30:00Z"
}
```

`POST /alerts/evaluate` sans corps, réponse `{evaluated_pairs, created_alerts, evaluated_at}`. `GET /alert-settings` : `{district_id, window_days, reference_periods, multiplier, minimum_reports, updated_at}`. `PUT /alert-settings` : `{window_days: 7, multiplier: 2, minimum_reports: 5}` (exemple de forme ; JSON réel avec clés entre guillemets). Validation proposée w=1..9, k>0, m>=1 ; quatre fenêtres de référence fixes. Réévaluer après changement, sans réécrire les snapshots.

## 7. P-O5 — traitement des alertes

Transitions autorisées : `pending -> validated`, `pending -> rejected`, `validated -> closed`. Rejetée/clôturée = terminal. Pas de clôture automatique. `PATCH /alerts/{id}/status` :

```json
{"status":"validated","comment":"Signal sanitaire examiné par le superviseur."}
```

Commentaire non vide requis. Retour 200 avec l'alerte ; 409 si transition interdite ou état concurrent incompatible. Historique paginé : `{id, alert_id, previous_status, new_status, comment, changed_by, created_at}` ; création automatique avec `changed_by=null`, `previous_status=null`. Transition et historique atomiques.

## 8. P-O6 — prévention ciblée

`POST /management/messages` : `{title, content, syndrome_id, locality_ids, alert_id, source_url, status}` ; `locality_ids` liste non vide, `alert_id`/`source_url` facultatifs, status `draft` (défaut) ou `published`. Seul le superviseur publie ; le serveur attribue auteurs et dates. Les contenus sont rédigés/validés par le superviseur. PATCH partiel (mêmes champs, statut `archived` permis) ; réviser et valider avant republication. Si un message est lié à une alerte, cohérence syndrome/localité/district obligatoire ; publication liée à une alerte seulement si validée ou clôturée. Les messages préventifs généraux peuvent être publiés sans alerte.

`GET /prevention/messages?locality_id=<UUID>` : liste paginée des messages publiés ciblant cette localité, prioritaires en premier puis `published_at DESC, id DESC`. Priorité si `alert_id` pointe vers une alerte actuellement `validated` dont la localité est celle demandée ; le frontend affiche « Alerte dans votre zone ». Après clôture, perte de priorité, mais message toujours lisible. Aucun message brouillon/archivé dans le fil public.

Exemple d'un élément (contenu fictif à faire valider) :

```json
{
  "id": "77777777-7777-4777-8777-777777777777",
  "title": "Message de prévention",
  "content": "Contenu validé par le superviseur de démonstration.",
  "syndrome_id": "33333333-3333-4333-8333-333333333333",
  "alert_id": "66666666-6666-4666-8666-666666666666",
  "source_url": null,
  "published_at": "2026-12-05T11:00:00Z",
  "is_priority": true
}
```

Les réponses de gestion ajoutent `locality_ids`, `status`, `created_at`, `updated_at`, `created_by`, `published_by`. Les listes de gestion peuvent filtrer `status`, `syndrome_id`, `locality_id`.

## 9. Erreurs normalisées

```json
{"error":{"code":"FORBIDDEN","message":"Permissions insuffisantes.","details":[]}}
```

200 succès ; 201 création ; 400 règle métier invalide (`BUSINESS_RULE_VIOLATION`) ; 401 authentification (`UNAUTHORIZED`) ; 403 autorisation (`FORBIDDEN`) ; 404 introuvable ou UUID hors périmètre (`NOT_FOUND`) ; 409 conflit (`CONFLICT`) ; 422 validation (`VALIDATION_ERROR`) ; 429 limitation (`RATE_LIMITED`) ; 500 interne (`INTERNAL_ERROR`) ; 503 indisponible (`SERVICE_UNAVAILABLE`). `details` : tableau d'objets `{field, message}` si nécessaire. Adapter les exceptions FastAPI au format ; ne jamais renvoyer de stack trace ou de secret. Pagination standard : `{items: [], total: 0, page: 1, page_size: 20, total_pages: 0}`.

## 10. Intégration Git et stack de l'équipe

- Monorepo `vigie-ci/` : `frontend/`, `services/auth/`, `services/surveillance/`, `docs/` (ces trois contrats), `database/`, `scripts/`, `README.md`, `JOURNAL_IA.md`, `SYNTHESE.md`, `.env.example`, `.gitignore`, `docker-compose.yml` si Docker retenu. Nouveau dépôt créé pendant le sprint.
- Branches `main` (stable), `develop` (intégration), `feature/auth`, `feature/surveillance`, `feature/frontend`. PR vers develop, merge régulier, tests avant main. Conventional Commits, ex. `feat(surveillance): implement alert detection`. Toute modification de contrat est discutée et commitée avec version/date ; prévenir frontend avant changement incompatible.
- Chaque service : `app/main.py`, `core/`, `models/`, `schemas/`, `routers/`, `services/`, `migrations/`, `tests/`, `requirements.txt`, `alembic.ini`. Surveillance ajoute `scripts/seed_reports.py`.
- Python 3.12, FastAPI, Uvicorn, SQLAlchemy 2, Psycopg 3, Alembic, Pydantic 2, pydantic-settings, PyJWT[crypto], pwdlib[argon2] (Auth), pytest, httpx ; ordonnanceur local facultatif. Épingler les versions après test. PostGIS non indispensable au MVP ; graphiques côté frontend. Pas de NumPy/ML obligatoire.
- `.env.example` sans secret ; variables DB/JWT selon AUTH_CONTRACT, `APP_ENV=development`, `APP_TIMEZONE=UTC`, `AUTH_PORT=8001`, `SURVEILLANCE_PORT=8002`, `CORS_ORIGINS=["http://localhost:3000"]`. Ignorer `.env`, `.env.*` sauf `.env.example`, `.venv/`, `__pycache__/`, `.pytest_cache/`, `keys/`, `*.pem`, `node_modules/`, `dist/`.

## 11. Tests d'acceptation avant gel

| Code | Validation minimale |
|---|---|
| P-O1 | Citoyen sans token et ASC connecté soumettent ; signalements visibles au superviseur sans manipulation technique |
| P-O2 | Trois niveaux, règles affichées, prudence médicale et orientation haute conforme ; sources vérifiées avant implémentation |
| P-O3 | Localité la plus touchée identifiée ; courbe 30 jours, jours à zéro, filtres combinés |
| P-O4 | Cas normal, égalité au seuil, minimum non atteint, référence nulle, bornes J-35/J-8/J-7/J-1/J, couple distinct, paramètres modifiés, absence de doublons |
| P-O5 | Validation/rejet/clôture, commentaires, historique, transitions invalides et accès hors district refusés |
| P-O6 | Message publié dans localité ciblée ; priorité après validation ; brouillons invisibles ; autre localité non ciblée |
| P-O7 | Tests RBAC du contrat Auth et mots de passe hachés |
| P-O8 | >=300 fictifs, 45 jours, >=8 localités, foyer détecté, seed relançable |

Scénario imposé <3 min : citoyen signale et reçoit vigilance → superviseur voit signalement → examine justification du foyer injecté → valide et publie → citoyen voit le message prioritaire. Tester hors Internet. Le jury peut demander un changement de paramètre. Tenir JOURNAL_IA.md au fil des usages (heure, outil, tâche, résumé du prompt, résultat retenu/corrigé). Gel le 6 décembre 2026 à 07h30 : dépôt, ZIP, README, journal et fiche de synthèse.

## 12. À valider collectivement

Les routes, formats, ports, RBAC détaillé, choix `created_at`, généralisation des fenêtres, état anti-doublon, configuration JWT, comptes de démo et règles médicales sont des décisions proposées, non des exigences supplémentaires officielles. Vérifier la conformité au règlement et au cahier des charges. Ces documents ne contiennent ni code opérationnel ni protocole médical validé.
