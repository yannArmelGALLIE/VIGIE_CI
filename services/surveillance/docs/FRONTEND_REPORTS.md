# Signalements : intégration frontend

Base locale : `http://localhost:8002`. Swagger : `/docs`. Les UUID ci-dessous sont fictifs ; récupérer les référentiels actifs depuis Auth et les questions depuis Surveillance.

## Création

`POST /api/v1/reports` sans Authorization pour un citoyen ; `Authorization: Bearer <JWT Auth>` pour un ASC de la localité. Un token invalide est refusé, jamais ignoré.

```json
{
  "syndrome_id": "33333333-3333-4333-8333-333333333333",
  "locality_id": "22222222-2222-4222-8222-222222222222",
  "onset_date": "2026-12-04",
  "age_group": "25-44",
  "sex": "unspecified",
  "household_count": 2,
  "severity_answers": {}
}
```

Cet exemple illustre le format, pas un questionnaire médical valide. Remplacer `severity_answers` par **toutes** les questions de la version approuvée et leurs réponses booléennes. Aucun `id`, `reported_by`, `source`, `vigilance_level` ou `created_at` dans la requête.

Exemple contractuel 201, uniquement lorsque les règles approuvées permettent une classification :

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

État livré sans validation clinique :

```json
{"error":{"code":"SERVICE_UNAVAILABLE","message":"Service temporairement indisponible.","details":[]}}
```

HTTP 503 : aucun signalement créé. HTTP 422 : références/entrée/réponses invalides ; HTTP 401 : token invalide ; HTTP 403 : rôle ou localité interdits. Ne pas réessayer automatiquement un POST après une réponse réseau perdue : le contrat n'inclut pas de clé d'idempotence des soumissions réelles.

## Lecture

`GET /api/v1/reports?page=1&page_size=20&start_date=2026-12-01&end_date=2026-12-05`

JWT ASC ou superviseur obligatoire. Filtres optionnels : `locality_id`, `syndrome_id`, `start_date`, `end_date`, `vigilance_level`, `source`. Dates inclusives sur `created_at` UTC, ordre `created_at DESC, id DESC`. Pas de filtre implicite de 30 jours pour cette liste (celui du dashboard ne s'applique pas ici).

```json
{
  "items": [{
    "id": "55555555-5555-4555-8555-555555555555",
    "syndrome_id": "33333333-3333-4333-8333-333333333333",
    "locality_id": "22222222-2222-4222-8222-222222222222",
    "onset_date": "2026-12-04", "age_group": "25-44", "sex": "unspecified",
    "household_count": 2, "severity_answers": {}, "vigilance_level": "high",
    "source": "citizen", "created_at": "2026-12-05T10:30:00Z"
  }],
  "total": 1, "page": 1, "page_size": 20, "total_pages": 1
}
```

`GET /api/v1/reports/55555555-5555-4555-8555-555555555555` retourne l'objet de `items` seul. Pas d'identité du déclarant. 404 pour un UUID absent ou hors périmètre ; 403 pour un filtre de localité hors périmètre. Un ASC ne peut consulter que sa localité, un superviseur son district ; l'admin n'a pas ces droits.

## Règles publiques

`GET /api/v1/orientation/rules` est public et fonctionne sans PostgreSQL :

```json
{
  "version": "pending-validation-1",
  "source_urls": [
    "https://www.who.int/news-room/fact-sheets/detail/cholera",
    "https://www.who.int/news-room/fact-sheets/detail/dengue-and-severe-dengue"
  ],
  "questions": [], "levels": [], "rules": [],
  "disclaimer": "Cet outil ne pose pas de diagnostic."
}
```

Aucune question inventée côté frontend. Tant que cette version est en attente, afficher l'indisponibilité du classement. Le moteur ne dépend d'aucune API Internet au runtime.
