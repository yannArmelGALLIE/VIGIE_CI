# Audit de compatibilité Flutter ASC — Backend-2

Date : 5 décembre 2026. Branche vérifiée : `feature/backend-2`.
Audit uniquement : aucun fichier du dépôt, fichier métier, contrat partagé ou migration modifié. Les modifications de la Mission 08 et les fichiers du kit démo déjà présents sont conservés.

Contrôle final : code, migrations et tests identiques à leurs empreintes de début d'audit. Une modification concurrente de `.env` a été détectée ; l'audit ne l'a ni édité ni restauré. Les paramètres réseau/CORS explicitement relus sur liste blanche sont inchangés. Aucun secret n'a été affiché. Les observations de configuration ne constituent pas une garantie sur un futur redémarrage.

## Diagnostic

L'intégration ne se résume pas à changer deux URL : le parseur de liste, les filtres, les identifiants et certains libellés Flutter doivent être adaptés. Les routes obligatoires de signalement/prévention existent. La carte demandée n'existe pas. Les alertes ne sont pas accessibles aux ASC. Aucun statut de traitement des signalements ni indice de vigilance sur 100 n'existe, et leur ajout n'est pas justifié par les contrats.

**Deux états à distinguer :** le fichier normal `config/orientation.json` est `pending_validation`, avec questions/règles vides et création indisponible pour une entrée par ailleurs valide. Le processus accessible sur `127.0.0.1:8002` répond actuellement `demo_only`, version `DEMO-FICTIVE-1`, avec trois questions fictives. Ce mode permet une recette technique avec données fictives ; il ne valide pas cliniquement P-O2.

## Preuves et limites de l'audit

Sources locales examinées : routes reports/orientation/messages/alerts/dashboard et enregistrement dans `app/main.py` ; schémas `business.py` et `common.py` ; modèle Report et migration 0002 ; services reports/orientation/détection ; sécurité et autorisation ; configuration normale, scripts de lancement/démo/seed ; documentation d'intégration et README ; tests unitaires et d'intégration existants. Le contrat Flutter joint est comparé aux trois contrats communs de `VIGIE_CI_Contrats_Techniques.zip` (version 1.0, propositions du 05/12/2026).

Le cahier officiel intégral n'est pas disponible dans ce dépôt : les clauses fournies P-O2 et P-O8 et les contrats existants sont les références utilisables. On ne prétend pas avoir validé l'intégralité du cahier officiel. Aucun code Flutter n'a été fourni : ses attentes sont celles de son document, pas une inspection de ses parseurs.

Le checkout local ne contient que le service Surveillance. Aucun code Backend-1 n'a été inspecté ; `/openapi.json` sur `127.0.0.1:8001` n'était pas accessible. Cela ne signifie pas qu'Auth n'existe pas sur le poste du coéquipier. Pour Auth, les formats ci-dessous sont **contractuels, pas des réponses de service observées**.

Contrôles réellement exécutés sans écriture métier :

| Contrôle | Résultat |
|---|---|
| GET `http://127.0.0.1:8002/openapi.json` | 200 ; routes concordantes avec le code ; aucune route map |
| GET `/api/v1/orientation/rules` | 200 ; `X-Orientation-Status: demo_only`, version `DEMO-FICTIVE-1`, 3 questions |
| GET `/api/v1/reports` sans jeton | 401, enveloppe d'erreur commune |
| GET `/api/v1/public/map/localities` et `/api/v1/map/localities` | 404, enveloppe commune |
| Préflight POST reports, origine `http://localhost:3000` | 200, origine autorisée |
| Même préflight, origine `http://localhost:5173` | 400, origine non autorisée |
| `pytest tests/unit -q` | **238 réussis**, 0 échec/ignoré ; 30,11 s ; 2 avertissements de dépréciation |

La précédente Mission 08 a exécuté 367 tests, dont 129 d'intégration PostgreSQL isolée. Cette suite PostgreSQL n'a pas été relancée pour cet audit sans changement métier. Aucun login réel, POST métier, migration, seed, lecture de signalements réels ou changement de configuration n'a été effectué. Les exemples de succès sont issus des schémas/code et des fixtures, pas des données personnelles d'une base existante.

Pièces de vérification : [OpenAPI Surveillance capturé](SURVEILLANCE_OPENAPI_ASC_AUDIT.json) et [résultats unitaires JUnit](FRONTEND_ASC_AUDIT_TESTS.xml). Les exemples JSON des documents ont aussi été parsés ; les exemples métier applicables ont été validés avec les schémas Pydantic actuels. Aucune clé, mot de passe ou jeton n'est inclus dans ces pièces.

## Matrice des endpoints

Toutes les routes sont préfixées `/api/v1`, sauf `/docs`, `/openapi.json`, `/health`. « Public » = aucun jeton requis. Tous les GET ci-dessous n'ont **aucun corps JSON d'entrée**. Les formes détaillées et exemples JSON figurent dans [FRONTEND_ASC_INTEGRATION.md](FRONTEND_ASC_INTEGRATION.md).

| Demande / existence réelle | Méthode et chemin exact | Rôles / paramètres | Entrée → sortie réelle ou contractuelle | Statut et divergence | Adaptation / responsable |
|---|---|---|---|---|---|
| Connexion Auth : non vérifiable localement, prévue au contrat | POST Auth `/api/v1/auth/login` | Public ; aucun paramètre de query prévu | `{username,password}` → contractuellement `{access_token,token_type,expires_in,user}` ; user contient id, username, role, district_id, locality_id | **HORS RESPONSABILITÉ BACKEND-2**. UUID, pas `user-1`. `full_name` et matricule non garantis par la réponse login du contrat | Backend-1 confirme OpenAPI, compte fictif actif et rattachements. Flutter accepte `token_type` supplémentaire, refuse les rôles hors ASC |
| Profil Auth : prévu, non vérifié | GET Auth `/api/v1/auth/me` | Authentifié ; Bearer | Aucun corps → objet user directement, selon contrat, pas nécessairement enveloppé dans `user` | **HORS RESPONSABILITÉ BACKEND-2** | Backend-1 confirme format déployé ; Flutter gère expiration/renouvellement par reconnexion |
| Syndromes : prévus chez Auth, non vérifiés | GET Auth `/api/v1/syndromes` | Public, actifs ; `include_inactive=true` réservé admin selon contrat | Aucun corps → tableau `{id,code,name,description,is_active}` selon schéma commun, champs réellement exposés à confirmer | **HORS RESPONSABILITÉ BACKEND-2**. Quatre codes partagés ; `other` non pris en charge par l'orientation | Flutter retire/désactive « autre signe » du parcours soumis ; ajout éventuel coordonné, pas un seed improvisé |
| Localités : prévues chez Auth, non vérifiées | GET Auth `/api/v1/localities` | Public ; filtre `district_id` UUID ; actifs, accès inactifs admin | Aucun corps → tableau du référentiel : id,district_id,name,latitude/longitude éventuellement null,is_active ; projection à confirmer | **HORS RESPONSABILITÉ BACKEND-2**. UUID et coordonnées non garanties présentes/non nulles | Garder port 8001/adresse Auth réelle ; ne pas dupliquer le référentiel dans Backend-2 |
| Districts : prévus chez Auth, non vérifiés | GET Auth `/api/v1/districts` | Public, actifs ; inactifs admin | Aucun corps → tableau id,name,is_active selon contrat ; projection à confirmer | **HORS RESPONSABILITÉ BACKEND-2** | Garder `districts` malgré le libellé région ; identifiants inchangés |
| Règles : existe | GET Surveillance `/api/v1/orientation/rules` | Public ; aucun paramètre | Aucun corps → `{version,source_urls,questions,levels,rules,disclaimer}` | **PARTIELLEMENT COMPATIBLE** : format proche ; questions obligatoirement associées à des codes non vides ; mode normal pending, mode courant fictif | Flutter filtre strictement par code, affiche statut/consignes, accepte source_urls. Aucun questionnaire clinique codé en dur ni changement à approved |
| Création : existe | POST Surveillance `/api/v1/reports` | Anonyme ou ASC de sa localité ; superviseur/admin interdits | ReportCreate → 201 `{id,source,vigilance_level,orientation,created_at}` ; format détaillé dans guide | **PARTIELLEMENT COMPATIBLE** : UUID, 6 âges, unspecified ; pas d'indice. Normal pending → 503 sans insertion ; démo uniquement fictive | Flutter adapte enums/UUID/questions et affichage ; équipe autorise le contexte de démo. Validation clinique séparée |
| Liste : existe | GET Surveillance `/api/v1/reports` | ASC : toute sa localité ; superviseur : district. `page,page_size,locality_id,syndrome_id,start_date,end_date,vigilance_level,source` | Aucun corps → `Page<ReportResponse>` avec items,total,page,page_size,total_pages | **PARTIELLEMENT COMPATIBLE** : Flutter attend tableau brut, statut et filtres non implémentés ; pas de filtre par auteur | Flutter parse items et pages ; remplace from/to/limit ; renomme activité locale ; pas de workflow inventé côté backend |
| Détail : existe | GET Surveillance `/api/v1/reports/{id}` | ASC/superviseur, UUID et périmètre imposé | Aucun corps → objet ReportResponse seul, mêmes champs que l'item de liste | **PARTIELLEMENT COMPATIBLE** : hors périmètre = 404 comme absent, pas 403 ; aucun status/indice/message d'orientation historique | Flutter gère 404 sans révéler l'existence d'une ressource hors zone ; fiche d'un signalement sans traitement |
| Messages : existe | GET Surveillance `/api/v1/prevention/messages` | Public ; `locality_id` UUID obligatoire, `page>=1`, `page_size=1..100` | Aucun corps → Page d'objets id,title,content,syndrome_id,alert_id,source_url,published_at,is_priority | **COMPATIBLE** pour la forme paginée. L'exemple Flutter `alert_id:null,is_priority:true` n'est pas cohérent avec le calcul réel | Flutter utilise le booléen reçu ; alerte validée liée et même localité requises pour priorité. Ne pas déduire un niveau sanitaire de cette pastille |
| Carte publique/ASC : absente | GET demandé `/api/v1/public/map/localities` ; autre chemin `/api/v1/map/localities` également absent | Aucun rôle/paramètre implémenté ; le bonus contractuel serait superviseur seulement | Aucun corps ; réponse actuelle 404 standard, aucun JSON carte | **NON IMPLÉMENTÉ**. La version publique demandée sort aussi du bonus contractuel | Flutter masque carte sanitaire/affiche indisponible, gère 404. Pas d'ouverture arbitraire des droits ni de niveaux de zone inventés |
| Alertes : existe, mais pas pour ASC | GET Surveillance `/api/v1/alerts` | Superviseur uniquement ; page,page_size,status,locality_id,syndrome_id,start_date,end_date | Aucun corps → Page<AlertResponse> (id,locality,syndrome,status,metrics,detected_at) pour superviseur ; ASC valide → 403 | **INCOMPATIBLE** avec un accès ASC | Maintenir RBAC ; cloche ASC via messages publics prioritaires. Aucune modification backend nécessaire |
| Activité via dashboard : routes existantes, accès ASC non prévu | GET Surveillance `/api/v1/dashboard/summary`, `/timeseries`, `/localities`, `/syndromes` | Superviseur uniquement ; filtres locality_id,syndrome_id,start_date,end_date | Aucun corps → agrégats superviseur documentés, ASC → 403 | **INCOMPATIBLE** avec réutilisation directe par ASC | Flutter agrège les pages de reports de sa localité ; ne pas ouvrir le dashboard superviseur |

## Réponses précises aux questions

### Statut et activité de l'agent

`reports.status` n'existe ni dans ReportCreate/ReportResponse, ni dans Report, ni dans les migrations actives. `transmis`, `en_attente`, `traite` ne sont pas des valeurs backend. Un 201 confirme un enregistrement, pas un processus de prise en charge. Ne pas déduire un état de traitement de `vigilance_level`, `source` ou d'une alerte statistique.

Seules les alertes ont `pending`, `validated`, `rejected`, `closed`, et les messages `draft`, `published`, `archived`. Ces états appartiennent à d'autres objets. Les cartes « En attente » et « Traités » doivent être retirées ou indiquées non disponibles, jamais remplies de faux zéros.

Le scope ASC est **la localité**, pas l'auteur. `source=asc` sélectionne les signalements de tous les ASC de cette localité. `reported_by` existe en interne mais n'est ni exposé ni un filtre disponible. Le libellé « mes signalements » ou « mon activité personnelle » serait donc trompeur : préférer « signalements ASC de ma localité ». Aucun identifiant d'auteur à exposer pour contourner cette limite.

### Valeurs et identifiants

| Sujet | Valeurs réelles |
|---|---|
| age_group | `0-4`, `5-14`, `15-24`, `25-44`, `45-64`, `65+` |
| sex | `male`, `female`, `unspecified` ; **pas `unknown`** |
| vigilance_level individuel | `low`, `moderate`, `high` uniquement |
| vigilance_index | Absent ; ne pas produire de score 0–100, même par conversion arbitraire des trois niveaux |
| Indice/niveau de localité | Aucun calcul/exposition de ce type ; une alerte communautaire n'est pas la vigilance d'une personne |
| Identifiants | UUID sérialisés en chaînes, ex. `33333333-3333-4333-8333-333333333333` ; jamais slug `syndrome-fever-*` ou `report-123` |
| Syndromes supportés | `fever_rash`, `fever_cough`, `acute_diarrhea`, `fever_only` ; les UUID sont fournis par Auth |
| Matricule / full_name ASC | Responsabilité Backend-1 ; pas de matricule dans les contrats lus. full_name existe dans le modèle user contractuel, mais pas garanti dans login/me. Ne pas inventer une valeur |

Un syndrome `other` éventuellement ajouté chez Auth ne rendrait pas le parcours compatible : le moteur n'a pas de questionnaire/règles pour ce code (et le modèle RuleSet borne les codes). Référence absente/inactive → 422 ; référence active sans orientation disponible → 503. Un cinquième code exige une décision commune et une validation de l'orientation, pas seulement une ligne en base.

### Pagination, filtres, erreurs

Pagination des reports/messages/alertes : `{items:[],total:0,page:1,page_size:20,total_pages:0}`. Maximum 100 par page. `total` concerne tous les résultats du filtre, pas seulement les items reçus. Report list : ordre fixe `created_at DESC, id DESC` ; dates inclusives UTC sur **created_at**, pas onset_date.

| Flutter souhaité | Interface réelle |
|---|---|
| `from`, `to` | `start_date`, `end_date` |
| `limit=3` | `page=1&page_size=3` |
| `sort=-created_at` | Omettre : tri déjà fixé ; aucun autre tri supporté |
| `status` sur reports | Non supporté : supprimer le filtre |
| Tableau direct | Lire `items` et les métadonnées ; parcourir toutes les pages pour le graphique |

Les paramètres de query non déclarés ne sont pas des filtres opérationnels : FastAPI peut les ignorer sans 422. Un 200 avec `from`, `limit` ou `status` ne prouve donc pas leur prise en compte. Les corps JSON, eux, interdisent les champs supplémentaires. Ne pas calculer 30 jours d'activité à partir des seuls 20 premiers résultats ; compléter les jours absents par zéro après récupération de toutes les pages et grouper selon UTC.

Format réel Backend-2, y compris 404 et 401 :

```json
{"error":{"code":"FORBIDDEN","message":"Permissions insuffisantes.","details":[]}}
```

401 : jeton absent sur route protégée, invalide/expiré, compte inactif ou droits obsolètes ; pas nécessairement simple expiration. 403 : rôle interdit ou filtre/localité explicitement hors scope. Détail par UUID absent **ou hors scope** : 404. 422 : entrée invalide. 503 : indisponibilité DB/clé/orientation, ne pas déconnecter automatiquement. Erreurs métier 400/409 selon route. `details` fournit des objets field/message volontairement génériques, pas de données soumises ou de secrets. Ne pas attendre `{"detail":...}` sur Backend-2 ; confirmer séparément l'implémentation Backend-1.

## Réseau et CORS constatés

IPv4 Wi-Fi observée : **10.17.214.152** ; `10.24.190.2` est une interface VMware, pas l'adresse Wi-Fi à communiquer. Les adresses peuvent changer. Configuration locale lue uniquement sur liste blanche de champs non secrets : host `0.0.0.0`, port 8002, environnement development ; aucune autre valeur de .env affichée.

Origines configurées : `http://localhost:3000`, `http://127.0.0.1:3000`, `http://10.17.214.22:3000`. Credentials CORS false ; Authorization et Content-Type autorisés. Méthodes GET/POST/PUT/PATCH/DELETE/OPTIONS. Le code expose `X-Orientation-Status`, `X-Detection-Mode`, `X-Detection-As-Of`. Origines avec `*` refusées par la validation. Ajouter seulement l'origine exacte réellement utilisée par Flutter Web si elle diffère ; ne pas confondre IP du serveur API et origine du frontend.

Base Surveillance candidate LAN : `http://10.17.214.152:8002/api/v1`. Vérifiée en loopback, **pas depuis le téléphone**. Même réseau, écoute LAN et pare-feu limité au réseau privé/équipe à vérifier. `0.0.0.0` est une adresse d'écoute, pas une URL client. Auth : obtenir son hôte réel auprès de Backend-1 ; `http://10.17.214.152:8001/api/v1` n'est utilisable que si Auth est effectivement lancé/exposé sur ce PC, ce qui n'est pas établi.

Les applications natives ne sont pas soumises au CORS du navigateur ; elles restent soumises au réseau, au pare-feu et aux politiques HTTP de leur plateforme. Un téléphone physique ne doit pas utiliser localhost pour joindre le PC. Aucun redémarrage, changement de pare-feu ou publication réseau réalisé par cet audit.

## Corrections minimales, par priorité

| Priorité | Correction / décision | Responsable | Changement backend métier nécessaire ? |
|---|---|---|---|
| P0 | Déterminer URL Auth, fournir compte ASC fictif actif, UUID de région/localité cohérents et clé publique de l'émetteur déjà coordonnée | Backend-1 / intégration | Aucun ajout Backend-2 ; vérifier l'intégration existante sans générer de nouvelles clés |
| P0 | Parseur paginé reports, UUID réels, noms de filtres, 6 âges et unspecified, erreurs communes | Flutter | Non |
| P0 | Traiter explicitement demo_only vs pending ; ne soumettre que des scénarios entièrement fictifs au kit actuel | Flutter / équipe | Non ; aucun passage clinique à approved |
| P0 | Résoudre IP, ports et origine web exacte ; contrôler depuis le terminal client | Déploiement Backend-1/2 + Flutter | Configuration CORS/écoute seulement si nécessaire, non appliquée ici |
| P1 | Retirer « autre signe », status de traitement et score 0–100 ; désactiver carte absente ; maintenir alertes réservées au superviseur | Flutter | Non |
| P1 | Afficher activité de la localité ; paginer complètement le graphique, dates UTC | Flutter | Non |
| P1 | Préparer/vérifier P-O8 : ≥300 fictifs, 45 jours, ≥8 localités, foyer réellement détectable ; comptes/ciblage de messages cohérents | Équipe, Backend-1 référentiels, Backend-2 seed/détection existants | Pas de nouveau mécanisme ; aucune insertion lancée ici |
| P1 | Recette citoyen/ASC → signalement → superviseur → alerte validée → prévention prioritaire ; consignes/disclaimer visibles | Équipe | Fonctionnalités existantes ; validation sanitaire toujours séparée |
| P2 | Agrégat ASC dédié si la pagination devient réellement coûteuse | Proposition coordonnée | Facultatif, pas nécessaire au sprint ; ne pas ouvrir les routes superviseur |
| P2 | full_name dans le profil, si utile et confirmé | Backend-1 / Flutter | Hors Backend-2 |
| P3 | Workflow de traitement reports, suivi individuel d'auteur, carte sanitaire publique, cinquième syndrome, matricule | Décision métier/contrat ultérieure | À reporter ; aucune migration opportuniste |
| P3 | Indice médical sur 100 | Non retenu sans fondement sanitaire | Ne pas implémenter |

**Liste des modifications Backend-2 réellement nécessaires au MVP ASC : aucune nouvelle route, colonne, migration, workflow ou permission.** Seule une adaptation de configuration réseau/CORS peut être nécessaire selon l'origine finale du build web. Un défaut réel identifié pendant la recette serait corrigé séparément ; il ne justifie pas de remplacer les contrats actuels. L'orientation clinique est un besoin de validation métier, pas un correctif technique permettant de contourner pending.

## P-O8 et données de démonstration

La demande Flutter « 5 localités, 5 syndromes, 10 signalements/30 jours » n'est pas le jeu final requis. Conserver au moins **300 signalements fictifs, 45 jours, 8 localités** et les **4 syndromes contractuels**, avec foyer. Le générateur existant propose 400, fenêtres 3/5/4/4/18, moyenne de référence 4, récent 18, seuil attendu 8 aux paramètres par défaut. Cela prépare des entrées, pas la preuve qu'une alerte existe déjà dans une base donnée.

Point d'intégration : sans `--demo-asc-id` explicite, le seed produit des signalements citoyens ; `source=asc` peut donc donner une liste vide malgré un dataset complet. Coordonner des comptes fictifs et leurs localités ; ne pas changer artificiellement source/reported_by ni usurper un compte réel. Les trois messages demandés pour la recette doivent être ciblés et publiés par un superviseur autorisé ; ne pas générer de contenu clinique non approuvé. Aucun effectif réel des bases existantes n'a été contrôlé par cet audit.
