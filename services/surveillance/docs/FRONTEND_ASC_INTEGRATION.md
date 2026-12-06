# Guide d'intégration Flutter ASC — interface actuelle

Date : 5 décembre 2026. À lire avec [la matrice de compatibilité](FRONTEND_ASC_COMPATIBILITY.md). Ce document décrit l'existant et les adaptations minimales ; aucun changement métier/migration effectué. Les UUID et données des exemples sont fictifs et doivent être remplacés par les références Auth effectives. Les exemples de POST ne sont **pas** des requêtes exécutées sur les bases existantes pendant l'audit.

## 1. URL et préparation

| Client | Surveillance | Auth |
|---|---|---|
| Outils sur le PC Backend-2 | `http://127.0.0.1:8002/api/v1` — accessible à l'audit | `http://127.0.0.1:8001/api/v1` seulement si Auth local ; non accessible à l'audit |
| Téléphone physique / autre PC sur Wi-Fi | `http://10.17.214.152:8002/api/v1` — adresse candidate, à tester depuis le client | `http://<IP_DU_SERVEUR_AUTH>:8001/api/v1` à fournir par Backend-1 |
| Émulateur Android standard sur le PC backend | `http://10.0.2.2:8002/api/v1` pour l'hôte de cet émulateur | `http://10.0.2.2:8001/api/v1` seulement si Auth tourne sur le même hôte ; sinon IP réelle Auth |

L'IP Wi-Fi observée peut changer. localhost d'un téléphone désigne le téléphone ; `0.0.0.0` n'est pas une URL à configurer dans Flutter. Si l'émulateur tourne sur le poste du développeur Flutter et le backend sur un autre PC, utiliser l'IP LAN du backend, pas 10.0.2.2.

Swagger Surveillance : `http://10.17.214.152:8002/docs` ; OpenAPI : `http://10.17.214.152:8002/openapi.json` (LAN à vérifier). Les chemins `/docs` et `/openapi.json` n'ont pas de préfixe `/api/v1`. Même convention prévue pour Auth, à confirmer sur son hôte. Aucun compte/mot de passe ne figure dans ce document : demander à Backend-1 un compte **fictif**, rôle asc, actif, rattaché à une localité et à sa région, via le canal privé de l'équipe.

Exemple de lancement Flutter, après remplacement de l'hôte Auth :

```powershell
flutter run --dart-define=VIGIE_DEMO=false --dart-define=AUTH_API_BASE_URL=http://<IP_AUTH>:8001/api/v1 --dart-define=SURVEILLANCE_API_BASE_URL=http://10.17.214.152:8002/api/v1
```

`VIGIE_DEMO=false` supprime les dépôts simulés du **client**. Cela ne transforme pas le backend `demo_only` en moteur clinique : la recette reste une simulation clairement affichée. Vérifier la concaténation des chemins : `/api/v1/reports`, jamais `/api/v1reports` ni `/api/v1/api/v1/reports`.

## 2. Auth et référentiels : contrat, à confirmer avec Backend-1

Entrée POST `/api/v1/auth/login` :

```json
{"username":"asc_demo","password":"<mot-de-passe-fictif-fourni-en-prive>"}
```

Forme **contractuelle** de sortie 200 (non observée sur un Auth actif pendant l'audit) :

```json
{
  "access_token": "<JWT-RS256>",
  "token_type": "bearer",
  "expires_in": 3600,
  "user": {
    "id": "00000000-0000-0000-0000-000000000301",
    "username": "asc_demo",
    "role": "asc",
    "district_id": "11111111-1111-4111-8111-111111111111",
    "locality_id": "22222222-2222-4222-8222-222222222222"
  }
}
```

GET `/api/v1/auth/me`, Bearer, sans corps : objet user directement selon le contrat. `full_name` et matricule doivent être confirmés, pas supposés. Les rattachements peuvent être null pour d'autres rôles dans le contrat général ; un ASC accepté par Surveillance doit avoir district_id et locality_id non nuls et cohérents. La décision d'accès appartient au backend, même si Flutter vérifie aussi role=asc.

GET publics `/api/v1/syndromes`, `/api/v1/districts`, `/api/v1/localities?district_id=<UUID>` : tableaux de référentiels actifs chez **Auth**, pas chez Surveillance. Exemples de formes contractuelles, projection exacte à confirmer dans son OpenAPI :

```json
[{"id":"33333333-3333-4333-8333-333333333333","code":"acute_diarrhea","name":"Diarrhée aiguë","description":null,"is_active":true}]
```

```json
[{"id":"11111111-1111-4111-8111-111111111111","name":"Région fictive","is_active":true}]
```

```json
[{"id":"22222222-2222-4222-8222-222222222222","district_id":"11111111-1111-4111-8111-111111111111","name":"Ville fictive","latitude":null,"longitude":null,"is_active":true}]
```

Résoudre syndrome_id depuis son code. Ne pas remplacer UUID par code/nom, ni sélectionner arbitrairement une localité différente de celle de l'ASC. Conserver les noms techniques districts/localities même si l'UI affiche régions/villes. Les quatre codes sont fever_rash, fever_cough, acute_diarrhea, fever_only ; retirer l'option other du parcours actuel.

## 3. Orientation publique

GET `/api/v1/orientation/rules`, sans corps ni token. Les six champs de réponse existent ; les règles publiques ont priority,description,level, et les questions key,label,syndrome_codes. `source_urls` est un champ réel supplémentaire par rapport à l'exemple Flutter.

Réponse du **mode normal configuré dans le dépôt**, non celle du processus de démo courant :

```json
{
  "version": "pending-validation-1",
  "source_urls": [
    "https://www.who.int/news-room/fact-sheets/detail/cholera",
    "https://www.who.int/news-room/fact-sheets/detail/dengue-and-severe-dengue"
  ],
  "questions": [],
  "levels": [],
  "rules": [],
  "disclaimer": "Cet outil ne pose pas de diagnostic."
}
```

En-tête normal : `X-Orientation-Status: pending_validation`. Ne pas inventer de questions ou classer automatiquement low : signaler l'indisponibilité. Le JSON candidat Mission 08 n'est pas activé et ne doit pas être chargé pour débloquer une démo.

Le processus observé à l'audit renvoie `X-Orientation-Status: demo_only`, version `DEMO-FICTIVE-1`. Ses clés sont `demo_fictif`, `demo_niveau_eleve`, `demo_niveau_modere`. Toutes concernent les quatre syndromes et sélectionnent des scénarios techniques. Le disclaimer commence par SIMULATION et contient la phrase obligatoire. Afficher les libellés reçus, ne pas les remplacer par des signes de gravité réels.

Les listes syndrome_codes sont obligatoires et non vides dans le modèle actuel : aucune convention backend « vide/absent = tous ». Chaque réponse du syndrome doit être présente, booléenne, sans clé étrangère au questionnaire. Une inconnue n'est pas false. Les descriptions publiques contiennent les conditions exactes générées depuis le moteur ; afficher le texte, sans recalculer le niveau côté Flutter.

## 4. Créer un signalement fictif pour la recette

POST `/api/v1/reports`. Pour ASC, Bearer valide ; pour citoyen, aucun en-tête Authorization. Un token présenté mais invalide est refusé (401), jamais traité comme citoyen. Superviseur/admin : 403. ASC hors localité : 403.

Exemple **exclusivement pour le kit demo_only et un environnement fictif autorisé**, avec références existantes à remplacer :

```json
{
  "syndrome_id": "33333333-3333-4333-8333-333333333333",
  "locality_id": "22222222-2222-4222-8222-222222222222",
  "onset_date": "2026-12-04",
  "age_group": "25-44",
  "sex": "unspecified",
  "household_count": 3,
  "severity_answers": {
    "demo_fictif": true,
    "demo_niveau_eleve": false,
    "demo_niveau_modere": true
  }
}
```

Format réel 201 dans ce scénario fictif (identifiant/heure illustratifs) :

```json
{
  "id": "55555555-5555-4555-8555-555555555555",
  "source": "asc",
  "vigilance_level": "moderate",
  "orientation": {
    "message": "SIMULATION — scénario modéré. Aucun conseil médical ; aucune conclusion sur votre santé.",
    "disclaimer": "Cet outil ne pose pas de diagnostic."
  },
  "created_at": "2026-12-05T10:30:00Z"
}
```

Les clés source et created_at sont bien présentes dans la réponse ; les accepter dans le parseur. Ne jamais envoyer id, source, reported_by, vigilance_level, vigilance_index, orientation_version, status ou created_at dans le corps : champs non autorisés → 422. Pas de score 0–100 : retirer le moniteur chiffré ou afficher « non disponible », jamais convertir arbitrairement low/moderate/high en nombre.

Contraintes : date YYYY-MM-DD non future en UTC ; age_group parmi les six tranches ; sex male/female/unspecified ; household_count entier strict entre 1 et 2147483647, incluant la personne signalée ; syndrome/localité actifs. Les booléens ne sont ni 0/1 ni chaînes. Le service calcule source et reported_by à partir de la session.

En mode normal pending, une entrée valide aboutit à 503 sans enregistrement, pas à ce 201. Une future configuration clinique effectivement approuvée imposerait pour high : « Rendez-vous sans attendre au centre de santé le plus proche ou appelez les secours. » Toujours afficher aussi « Cet outil ne pose pas de diagnostic. ». Les textes de simulation ne doivent pas être présentés comme des consignes sanitaires.

Ne pas réessayer automatiquement un POST après timeout/perte réseau : aucune clé d'idempotence des soumissions n'existe. Une création peut avoir été committée malgré une réponse perdue.

## 5. Liste, activité et détail

GET `/api/v1/reports?source=asc&page=1&page_size=3&start_date=2026-12-01&end_date=2026-12-05`, Bearer ASC. Locality_id facultatif : le serveur applique déjà la localité courante. Si fourni, il ne peut pas élargir ce périmètre. Les filtres syndrome_id/vigilance_level sont aussi disponibles. Aucun corps.

Réponse paginée réelle, données illustratives :

```json
{
  "items": [
    {
      "id": "55555555-5555-4555-8555-555555555555",
      "syndrome_id": "33333333-3333-4333-8333-333333333333",
      "locality_id": "22222222-2222-4222-8222-222222222222",
      "onset_date": "2026-12-04",
      "age_group": "25-44",
      "sex": "unspecified",
      "household_count": 3,
      "severity_answers": {"demo_fictif":true,"demo_niveau_eleve":false,"demo_niveau_modere":true},
      "vigilance_level": "moderate",
      "source": "asc",
      "created_at": "2026-12-05T10:30:00Z"
    }
  ],
  "total": 1,
  "page": 1,
  "page_size": 3,
  "total_pages": 1
}
```

GET `/api/v1/reports/55555555-5555-4555-8555-555555555555` renvoie **l'objet de items seul**, sans enveloppe et sans orientation.message/disclaimer historique. Il ne faut pas recalculer la consigne historique avec la version courante des règles. Aucun nom du déclarant, reported_by, status ou indice n'est exposé. Ressource absente ou hors scope : même 404 ; UUID mal formé : 422.

`source=asc` ne signifie pas « déclaré par moi ». Pour les derniers signalements : page=1,page_size=3, tri déjà décroissant sur created_at puis id. Pour l'activité 7/30 jours : start_date/end_date inclusifs UTC, récupérer toutes les pages avec page_size<=100 puis grouper par jour UTC et compléter les jours vides. Ne pas réutiliser le dashboard superviseur : il renverrait 403 à l'ASC. Les totaux représentent des signalements, pas des patients uniques ni des dossiers traités.

## 6. Prévention et cloche

GET `/api/v1/prevention/messages?locality_id=22222222-2222-4222-8222-222222222222&page=1&page_size=20`, public, aucun corps. Localité absente/inactive : 404 ; UUID invalide ou paramètre manquant : 422. Seuls les messages publiés et ciblés sont retournés, priorité d'abord puis published_at DESC,id DESC.

Exemple cohérent sans alerte liée, texte purement fictif :

```json
{
  "items": [
    {
      "id": "77777777-7777-4777-8777-777777777777",
      "title": "Message fictif de recette",
      "content": "Contenu de simulation, sans conseil médical.",
      "syndrome_id": "33333333-3333-4333-8333-333333333333",
      "alert_id": null,
      "source_url": null,
      "published_at": "2026-12-05T10:00:00Z",
      "is_priority": false
    }
  ],
  "total": 1,
  "page": 1,
  "page_size": 20,
  "total_pages": 1
}
```

Pour obtenir is_priority=true : message publié, alert_id non null, alerte actuellement validated et localité de cette alerte égale à la localité demandée. Après closed, le message peut rester visible mais la priorité disparaît. Utiliser ce booléen pour la cloche ASC ; il n'exprime pas le nombre d'alertes ou un statut de lecture. Les messages prioritaires peuvent être mis en évidence sans exposer les détails professionnels des alertes.

## 7. Carte et alertes

Les chemins `/api/v1/public/map/localities` et `/api/v1/map/localities` répondent 404 : pas de carte sanitaire implémentée. Gérer cet état/masquer la fonctionnalité dans Flutter, au lieu d'attendre seulement 403. Une carte géographique simple fondée sur des coordonnées publiques éventuellement fournies par Auth serait un affichage différent, sans couleurs/niveaux sanitaires fabriqués ; ce n'est pas un remplacement implicite du bonus cartographique.

GET `/api/v1/alerts` existe mais exige un superviseur. ASC valide → 403, anonyme → 401. Ne pas essayer de résoudre cela avec un token superviseur dans l'espace ASC. Pour documenter le format existant sans autoriser son usage ASC, voici un item de la réponse Page<AlertResponse> (chiffres fictifs contractuels) :

```json
{
  "id":"66666666-6666-4666-8666-666666666666",
  "locality":{"id":"22222222-2222-4222-8222-222222222222","name":"Ville fictive"},
  "syndrome":{"id":"33333333-3333-4333-8333-333333333333","name":"Diarrhée aiguë"},
  "status":"pending",
  "metrics":{
    "recent_count":18,"reference_count":16,"reference_average":4.0,"multiplier":2.0,
    "minimum_reports":5,"threshold":8.0,"window_days":7,"reference_periods":4,
    "recent_start_date":"2026-11-28","recent_end_date":"2026-12-04",
    "reference_start_date":"2026-10-31","reference_end_date":"2026-11-27",
    "increase_ratio":4.5
  },
  "detected_at":"2026-12-05T10:30:00Z"
}
```

Ces métriques ne sont pas un score médical et ne déterminent pas vigilance_level d'une localité. Ne pas utiliser les statuts d'alerte comme statuts des signalements.

## 8. Erreurs et CORS

401 réellement observé sur GET reports sans jeton :

```json
{"error":{"code":"UNAUTHORIZED","message":"Authentification requise ou invalide.","details":[]}}
```

422 de validation Pydantic, exemple de champ supplémentaire :

```json
{"error":{"code":"VALIDATION_ERROR","message":"Données de requête invalides.","details":[{"field":"body","message":"Champ supplémentaire interdit."}]}}
```

503 :

```json
{"error":{"code":"SERVICE_UNAVAILABLE","message":"Service temporairement indisponible.","details":[]}}
```

Gérer HTTP avant de parser le schéma de succès. 401 peut invalider la session professionnelle ; 403 n'est pas une expiration ; 404 de détail ne révèle pas si la ressource existe ailleurs ; 422 invite à corriger ; 503 ne signifie pas échec d'authentification. Les erreurs de validation peuvent avoir details vide quand émises par une règle métier, et ne donnent pas systématiquement le nom précis d'un champ.

CORS Backend-2 actuel : origines localhost:3000,127.0.0.1:3000,10.17.214.22:3000 en HTTP ; credentials false ; Authorization/Content-Type permis ; statuts orientation/détection exposés. Le préflight localhost:5173 a été refusé. Soit fixer le port du build web à une origine déjà autorisée, soit faire ajouter son origine exacte aux configurations des **deux** backends puis redémarrer selon le processus de l'équipe. Ne pas mettre `*` ni désactiver JWT. Le frontend natif n'est pas soumis à CORS ; vérifier séparément les politiques HTTP de développement de la plateforme.

## 9. Commandes PowerShell de recette

### Lecture seule, utilisable sur les services existants

```powershell
$surveillanceBase = 'http://10.17.214.152:8002/api/v1'
$authBase = 'http://<IP_AUTH>:8001/api/v1' # adresse fournie par Backend-1
Test-NetConnection -ComputerName 10.17.214.152 -Port 8002
$rulesHttp = Invoke-WebRequest -UseBasicParsing -Uri "$surveillanceBase/orientation/rules"
$rules = $rulesHttp.Content | ConvertFrom-Json
$rulesHttp.Headers['X-Orientation-Status']
$rules.version
$rules.questions | Select-Object key,label,syndrome_codes
Invoke-RestMethod -Uri "$authBase/syndromes"
Invoke-RestMethod -Uri "$authBase/districts"
```

Connexion fictive : ne pas coller un mot de passe ou afficher un JWT dans le terminal partagé. La commande suivante stocke la réponse sans l'imprimer ; elle doit être exécutée par l'équipe avec les identifiants fournis, pas un compte inventé :

```powershell
$ascCredential = Get-Credential -Message 'Compte ASC fictif fourni par Backend-1'
$loginBody = @{
  username = $ascCredential.UserName
  password = $ascCredential.GetNetworkCredential().Password
} | ConvertTo-Json
$authSession = Invoke-RestMethod -Method Post -Uri "$authBase/auth/login" -ContentType 'application/json' -Body $loginBody
Remove-Variable loginBody,ascCredential
if ($authSession.user.role -ne 'asc') { throw 'Compte ASC requis.' }
$ascHeaders = @{Authorization = "Bearer $($authSession.access_token)"}
$ascLocality = [string]$authSession.user.locality_id
if (-not $ascLocality) { throw 'Rattachement localité manquant.' }
$profile = Invoke-RestMethod -Uri "$authBase/auth/me" -Headers $ascHeaders
$reportPage = Invoke-RestMethod -Uri "$surveillanceBase/reports?source=asc&page=1&page_size=3" -Headers $ascHeaders
$reportPage | Select-Object total,page,page_size,total_pages
$messagePage = Invoke-RestMethod -Uri "$surveillanceBase/prevention/messages?locality_id=$ascLocality&page=1&page_size=20"
$messagePage | Select-Object total,page,page_size,total_pages
```

Ne pas imprimer la réponse login complète. `source=asc` peut être vide si les données seed sont citoyennes ; cela n'indique pas nécessairement une panne.

### Écriture de recette : uniquement après accord sur une base fictive

Les commandes suivantes sont proposées, **non exécutées pendant cet audit**. L'en-tête demo_only ne remplace pas la confirmation par l'opérateur que la base cible et ses utilisateurs sont entièrement fictifs et autorisés.

```powershell
if ($rulesHttp.Headers['X-Orientation-Status'] -ne 'demo_only') {
  throw 'Exemple réservé au kit de simulation explicite.'
}
$syndromes = Invoke-RestMethod -Uri "$authBase/syndromes"
$selectedSyndrome = @($syndromes | Where-Object code -eq 'acute_diarrhea')
if ($selectedSyndrome.Count -ne 1) { throw 'Référentiel actif attendu absent ou ambigu.' }
$reportBody = @{
  syndrome_id = [string]$selectedSyndrome[0].id
  locality_id = $ascLocality
  onset_date = [DateTime]::UtcNow.ToString('yyyy-MM-dd')
  age_group = '25-44'
  sex = 'unspecified'
  household_count = 1
  severity_answers = @{demo_fictif=$true;demo_niveau_eleve=$false;demo_niveau_modere=$true}
} | ConvertTo-Json -Depth 4
$createdReport = Invoke-RestMethod -Method Post -Uri "$surveillanceBase/reports" -Headers $ascHeaders -ContentType 'application/json' -Body $reportBody
$createdReport | Select-Object id,source,vigilance_level,created_at
$detail = Invoke-RestMethod -Uri "$surveillanceBase/reports/$($createdReport.id)" -Headers $ascHeaders
```

Pas de commande de migration requise pour ce contrat d'intégration. Ne pas lancer de seed/migration sur une base existante pour « tester » la connexion.

### Tests automatiques

```powershell
Set-Location 'C:\Users\ulric\Documents\Aduti\Surveillance\VIGIE_CI\services\surveillance'
.\.venv\Scripts\python.exe -m pytest tests/unit -q
# Suite complète sur cluster PostgreSQL temporaire distinct, si souhaitée :
.\.venv\Scripts\python.exe -m scripts.test_postgresql --junitxml asc-integration-tests.xml
```

Résultat de cet audit : **238 unitaires réussis**, deux avertissements préexistants OpenTelemetry/Starlette, aucun échec/ignoré. La commande PostgreSQL ci-dessus est fournie pour la recette, non relancée ici. Résultat historique Mission 08 : 367 réussis dont 129 intégration isolée ; ne pas le présenter comme une nouvelle exécution de cet audit.

## 10. Recette minimale avant bascule

1. Backend-1 confirme hôte, OpenAPI, compte fictif et rattachements. Le JWT doit correspondre à la clé publique déjà intégrée et aux droits courants d'Identity ; aucun contournement.
2. Depuis Flutter réel : contrôler les deux URL, réseau/CORS, revalidation du profil et UUID référentiels. Désactiver other/carte et libellés de traitement non fondés.
3. Vérifier affichage demo_only et consentement fictif ; soumettre un scénario, lire son 201 puis la fiche et la liste paginée. Tester les trois niveaux **fictifs**, sans les présenter comme validés médicalement.
4. Vérifier que l'activité concerne la localité ; consulter pages et période demandée ; vérifier refus de périmètre et 404 de détail sans divulgation.
5. Superviseur conserve son interface : voir le signalement, examiner un foyer du seed officiel, valider l'alerte, publier un message ciblé. ASC/citoyen voit le message prioritaire ; ASC n'accède pas aux alertes professionnelles.
6. Conserver P-O8 : ≥300 fictifs sur 45 jours et ≥8 localités. Le générateur courant en propose 400 ; ne pas le remplacer par dix lignes/30 jours. Préparer les auteurs ASC fictifs explicitement si l'écran filtre source=asc ; vérifier l'existence effective de l'alerte dans la base autorisée, pas seulement le dataset généré.

Aucun nouveau champ ou endpoint Backend-2 n'est nécessaire pour ce périmètre minimal. Les fonctionnalités non couvertes restent explicitement indisponibles ; leur ajout ferait l'objet d'une décision distincte après le sprint.
