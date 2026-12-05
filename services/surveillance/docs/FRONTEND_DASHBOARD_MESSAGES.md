# Mission 06 — Dashboard et prévention

Base API `/api/v1`. Toutes les routes ci-dessous exigent un JWT superviseur sauf le fil public. Aucun changement du schéma SQL. Erreurs normalisées existantes.

## Dashboard
GET `/dashboard/summary`, `/dashboard/timeseries`, `/dashboard/localities`, `/dashboard/syndromes`.
Filtres optionnels communs : `locality_id`, `syndrome_id`, `start_date`, `end_date`. Dates UTC inclusives, période par défaut 30 jours jusqu'à J ; max 366 jours. En mode simulation, J est la date analytique configurée. Les alertes pending/validated sont comptées indépendamment des dates, mais suivent les filtres localité/syndrome. Les personnes symptomatiques déclarées ne sont pas des patients uniques. Les jours absents valent zéro.

Exemple de structure de summary (chiffres illustratifs) :
```json
{"total_reports":7,"total_symptomatic_people_reported":19,"localities_count":1,"pending_alerts":1,"validated_alerts":0,"high_vigilance_reports":5}
```
Les trois autres routes renvoient directement un tableau JSON :
- timeseries : `date`, `reports_count`.
- localities : `locality_id`, `name`, `reports_count`, `symptomatic_people_reported`.
- syndromes : `syndrome_id`, `code`, `name`, `reports_count`.

## Prévention
- GET `/management/messages` (filtres `status`, `syndrome_id`, `locality_id`, `page`, `page_size`).
- POST `/management/messages` : crée un message draft ou published (201).
- PATCH `/management/messages/{id}` : modification partielle, archivage ou publication.
- GET `/prevention/messages?locality_id=UUID` : public, paginé, uniquement publié et ciblé. Priorité si alerte validated et localité de l'alerte = localité demandée ; après clôture, priorité disparaît.

Exemple de création (remplacer les UUID par ceux de la base, texte purement fictif) :
```json
{"title":"Simulation de prévention","content":"Message fictif pour tester la diffusion. Aucun conseil médical.","syndrome_id":"00000000-0000-0000-0000-0000000000c8","locality_ids":["00000000-0000-0000-0000-000000000064"],"alert_id":null,"source_url":null,"status":"draft"}
```
Pour lier une alerte, fournir son UUID. Elle doit avoir le même syndrome et sa localité doit être parmi les cibles. Publication autorisée pour les alertes validées/clôturées uniquement. Le superviseur contrôle le contenu et sa republication. PATCH `{"status":"published"}` après validation de l'alerte, ou `{"status":"archived"}` pour retirer du fil. Les modifications d'un message publié sont considérées comme une republication explicite par le superviseur (date et auteur actualisés). En gestion, `is_priority` indique qu'un message publié a une alerte validée ; côté public la priorité est relative à la localité. Le frontend doit rendre les contenus en texte, sans HTML injecté, et n'ouvrir que les URL HTTP(S) vérifiées.

Les exemples ne sont pas des messages sanitaires approuvés. Les règles d'orientation précédentes restent non validées.
