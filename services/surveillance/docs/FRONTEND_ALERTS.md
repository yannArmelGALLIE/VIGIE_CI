# Alertes et paramètres — contrat frontend Mission 05

Base `http://localhost:8002/api/v1`. Toutes ces opérations nécessitent un JWT Auth de **superviseur** et se limitent à son district courant. Anonyme 401 ; ASC/admin 403. Un district envoyé par le client ne donne aucun droit. Swagger : `/docs`.

| Méthode | Chemin | Réponse |
|---|---|---|
| GET | `/alerts` | Page d'alertes |
| GET | `/alerts/{id}` | Alerte et métriques historiques |
| PATCH | `/alerts/{id}/status` | Alerte après décision atomique |
| GET | `/alerts/{id}/history` | Page d'événements immuables |
| POST | `/alerts/evaluate` | Bilan de réévaluation du district, sans corps |
| GET | `/alert-settings` | Paramètres du district |
| PUT | `/alert-settings` | Paramètres remplacés, district réévalué |

## Listes et détails

Filtres de `/alerts` : `status`, `locality_id`, `syndrome_id`, `start_date`, `end_date`. Dates inclusives UTC sur `detected_at`, pas sur la date des signalements. Tri `detected_at DESC, id DESC`. Pagination `page=1&page_size=20`, taille maximale 100. Un filtre localité hors district donne 403 ; un UUID d'alerte hors district ou absent donne 404.

Exemple illustratif (les identifiants sont fictifs) :

```json
{
  "id": "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa",
  "locality": {"id": "00000000-0000-0000-0000-000000000064", "name": "Bouaké"},
  "syndrome": {"id": "00000000-0000-0000-0000-0000000000c8", "name": "Diarrhée aiguë"},
  "status": "pending",
  "metrics": {
    "recent_count": 18, "reference_count": 16, "reference_average": 4.0,
    "multiplier": 2.0, "minimum_reports": 5, "threshold": 8.0,
    "window_days": 7, "reference_periods": 4,
    "recent_start_date": "2026-11-28", "recent_end_date": "2026-12-04",
    "reference_start_date": "2026-10-31", "reference_end_date": "2026-11-27",
    "increase_ratio": 4.5
  },
  "detected_at": "2026-12-05T15:00:00Z"
}
```

La liste enveloppe ces objets dans `{"items":[],"total":0,"page":1,"page_size":20,"total_pages":0}`. Les noms proviennent des référentiels Identity. Une alerte statistique signale une situation à examiner ; elle ne confirme pas une épidémie. `recent_count` compte des signalements, jamais des patients uniques. `increase_ratio` est `null` lorsque la moyenne historique est nulle. Ne pas recalculer les métriques depuis les paramètres courants : elles décrivent le déclenchement historique.

Précision : la comparaison serveur utilise Decimal sans arrondi. Le seuil JSON est reconstitué exactement à partir du multiplicateur et de la moyenne historiques immuables. La colonne existante NUMERIC(14,4) peut arrondir sa cinquième décimale ; voir README. Le frontend peut arrondir l'affichage mais ne doit pas utiliser cet arrondi pour décider du déclenchement.

## Décisions et historique

```json
{"status":"validated","comment":"Signal fictif examiné pour la démonstration."}
```

Transitions : `pending → validated`, `pending → rejected`, `validated → closed`. `rejected` et `closed` sont terminaux. Toute autre transition, y compris une répétition, donne 409. Commentaire non blanc obligatoire ; `changed_by`, dates, métriques et autres champs interdits dans le corps. Le serveur prend l'auteur dans le JWT vérifié. En cas de 409, recharger l'alerte avant de proposer une nouvelle décision.

Historique paginé, tri `created_at DESC, id DESC` :

```json
{
  "items":[{
    "id":"bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb",
    "alert_id":"aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa",
    "previous_status":null,"new_status":"pending",
    "comment":"Franchissement du seuil statistique ; signal à examiner, pas un diagnostic.",
    "changed_by":null,"created_at":"2026-12-05T15:00:00Z"
  }],
  "total":1,"page":1,"page_size":20,"total_pages":1
}
```

Une décision humaine ajoute son UUID d'auteur et le statut précédent. Aucun endpoint de modification/suppression de l'historique.

## Paramètres et évaluation

PUT :

```json
{"window_days":7,"multiplier":2,"minimum_reports":5}
```

`window_days` entier 1..9 ; `multiplier` décimal positif, trois décimales maximum (NUMERIC(8,3)) ; `minimum_reports` entier 1..2147483647. `reference_periods` reste fixé à quatre, interdit à l'écriture. Pas de `district_id` ou `updated_by` dans le corps.

GET/PUT :

```json
{"district_id":"11111111-1111-4111-8111-111111111111","window_days":7,"reference_periods":4,"multiplier":2.0,"minimum_reports":5,"updated_at":"2026-12-05T15:00:00Z"}
```

La première lecture matérialise les paramètres par défaut, sans auteur humain. PUT met à jour l'auteur et réévalue dans la même transaction : si la détection échoue, la modification entière est annulée (503). Aucune justification antérieure n'est réécrite et aucune alerte n'est clôturée automatiquement.

POST `/alerts/evaluate` (sans corps) :

```json
{"evaluated_pairs":28,"created_alerts":1,"evaluated_at":"2026-12-05T15:00:00Z"}
```

Les nombres dépendent des couples présents (signalements ou état de détection). Une répétition avec le même épisode donne zéro nouvelle alerte.

## Erreurs, simulation et exploitation

401/403/404/409/422/503 suivent l'enveloppe standard `{"error":{"code":"...","message":"...","details":[]}}`. Les erreurs SQL et secrets ne sont jamais renvoyés. En cas de 503, aucune transaction partielle de paramètres/décision n'est validée. Le POST de signalement reste un succès 201 après son commit même si la notification du moteur échoue ; ne pas répéter la soumission pour cette raison.

En mode simulation, les réponses de ces routes incluent `X-Detection-Mode: simulation-fictive` et `X-Detection-As-Of: 2026-12-05`, exposés par CORS. Afficher visiblement « Simulation — données fictives — référence 05/12/2026 ». Les fenêtres dans les métriques constituent aussi une trace de la date utilisée. `detected_at` et `evaluated_at` restent des dates réelles d'exécution ; elles ne sont pas falsifiées. Le frontend n'est pas modifié par cette mission.
