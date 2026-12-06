# VIGIE CI

Application mobile citoyenne de surveillance sanitaire communautaire pour
ADUTI Digital Day 2026. Le citoyen signale anonymement, sans compte ni token.
Les espaces ASC, superviseur et administrateur sont hors du périmètre mobile.

## État du dépôt

Le dépôt ne contenait aucun fichier suivi lors de son audit. Cette première
initialisation prépare uniquement le socle Flutter dans `frontend/`; les
services backend et les contrats ne sont pas présents dans ce dépôt. Les
contrats consultés sont des propositions version 1.0, à valider avec l'équipe,
et les services décrits ne sont pas encore implémentés.

## Arborescence proposée

```text
frontend/
  lib/
    app/                   # composition de l'application
    core/
      config/              # configuration des URL
      network/             # clients et erreurs HTTP
      router/              # navigation
      theme/               # identité visuelle
    features/
      citizen/
      reports/
      prevention/
    shared/
      models/
      widgets/
  test/
```

Les services `services/auth/`, `services/surveillance/`, les contrats versionnés,
les migrations et les scripts de démonstration restent à intégrer dans le
monorepo après validation de leur périmètre. L'application mobile n'utilisera
que les routes publiques; les outils des professionnels restent côté backend
ou dans un client distinct.

## Parcours citoyen actuel

Le parcours va du splash au choix de localité, puis à l'accueil citoyen. La
liste provient de `GET /api/v1/localities`; erreurs réseau et réponses
invalides sont affichées avec une action de nouvelle tentative. La sélection
est gardée en mémoire jusqu'à la fermeture de l'application.

Le signalement charge les syndromes et les questions/règles depuis les API,
puis envoie le signalement anonyme à `POST /api/v1/reports`. L'écran de résultat
affiche uniquement l'orientation et l'avertissement retournés par le serveur.
Le fil de prévention appelle
`GET /api/v1/prevention/messages?locality_id=<UUID>` et n'affiche que les
messages publiés renvoyés pour la localité sélectionnée, avec pagination. La
mention « Alerte dans votre zone » dépend du champ `is_priority` fourni par
l'API. Aucun endpoint public d'alertes locales n'est défini dans le contrat.
Les endpoints décrits sont des propositions : le backend réel n'a pas été
validé en réseau.

## Prérequis et lancement

Installer Flutter (SDK 3.47 ou supérieur, Dart 3.13 ou supérieur), puis :

```sh
cd frontend
export PATH="$PWD/.tooling/flutter/bin:$PATH"
flutter pub get
flutter analyze
flutter test
flutter run
```

`flutter analyze` et `flutter test` passent. L'application tourne sur le
simulateur iOS (iPhone 17, iOS 27.2) et dans Chrome. Le toolchain Android
n'est pas configuré faute d'Android SDK. Les runners Android/iOS sont présents
dans le dépôt. Le SDK Flutter utilisé est local et ignoré par Git, sous
`frontend/.tooling/flutter`; il n'est pas ajouté au `PATH` global.

Sur Xcode 27, l'application `Simulator.app` n'existe plus : la fenêtre du
simulateur s'ouvre avec **Device Hub** (`Xcode ▸ Open Developer Tool ▸ Device
Hub`, ou `open /Applications/Xcode.app/Contents/Applications/DeviceHub.app`).

Dans une fenêtre plus large qu'un téléphone (Chrome, macOS), l'application est
présentée dans un cadre de 390 points de large, centré : les planches sont
dessinées pour un téléphone et ne doivent pas être étirées.

## Mode simulation

Tant que les services Auth et Surveillance ne répondent pas, l'application
démarre sur un jeu de données de démonstration : localités, syndromes,
questions de gravité, messages de prévention et calcul du niveau sont servis
localement par `frontend/lib/core/demo/demo_repositories.dart`. Tout le
parcours citoyen est donc navigable sans backend.

Ces données viennent de la maquette et du contrat d'API. Les conduites à tenir
des niveaux faible et modéré restent des textes à trous : le contrat impose que
ces règles proviennent de références sanitaires validées, elles ne seront pas
écrites côté client. Le niveau renvoyé en simulation reprend l'aperçu de la
maquette (aucun « oui » : faible, un seul : modéré, deux ou plus : élevé) ; ce
n'est pas un protocole clinique, le calcul réel appartient au serveur.

Dès que le backend répond, lancer avec :

```sh
flutter run --dart-define=VIGIE_DEMO=false
```

Toute l'application est composée en **Figtree** (Google Fonts, licence OFL).
Les cinq graisses sont embarquées dans `frontend/assets/fonts/`, donc aucune
dépendance au réseau à l'exécution. La fabrique `vigieText()` conserve le nom
de famille des planches en commentaire mais applique toujours la police du
thème : il n'y a plus qu'une police dans le projet.

L'application n'utilise aucune identité officielle : ni logo, ni nom de
ministère. L'en-tête, l'écran d'ouverture et les paramètres ne portent que le
mot-logo « VIGIE CI » et son tracé de pouls. Les illustrations fournies par
l'équipe sont
dans `frontend/assets/images/` : `hero_vigie_ci.png` (écran d'ouverture),
`illu_signalement.jpg` (carte « Signaler un cas »), `illu_mains.jpg`,
`illu_eau.jpg`, `illu_vaccin.jpg`, `illu_moustiquaire.jpg` (cartes de
prévention), `syndrome_*.jpg` (les quatre tuiles de signes), `age_*.jpg` et
`sexe_*.jpg` (avatars du formulaire), `illu_foyer.jpg` (question du foyer).
Elles sont recadrées et redimensionnées pour l'application ; les fichiers
sources, plus lourds, restent dans le dossier sans être déclarés dans
`pubspec.yaml`, donc hors du paquet final.

Seuls les quatre pictogrammes des raccourcis de l'accueil (Signaler, Carte,
Alertes, Prévention) restent vectoriels, faute d'images pour les quatre. Le reste
des dessins (carte, personnages, pictogrammes, tracé cardiaque du logotype)
est vectoriel et rendu dans l'application.

Les URL par défaut suivent les contrats consultés :

- Auth : `http://localhost:8001/api/v1`
- Surveillance : `http://localhost:8002/api/v1`

Pour un émulateur Android, remplacer `localhost` par `10.0.2.2` :

```sh
flutter run \
  --dart-define=AUTH_API_BASE_URL=http://10.0.2.2:8001/api/v1 \
  --dart-define=SURVEILLANCE_API_BASE_URL=http://10.0.2.2:8002/api/v1
```

En appareil physique, utiliser l'adresse LAN de la machine backend. Le HTTP
non chiffré est autorisé seulement pour le debug Android et le réseau local
iOS; un déploiement doit employer HTTPS.

## Écran de vigilance

Le résultat du signalement s'affiche sur `/citizen/report/vigilance`, une fois
la réponse du serveur reçue : un bandeau « Signalement envoyé » qui s'efface
au bout de trois secondes, un cœur qui bat à la cadence du niveau avec son
tracé d'électrocardiogramme, le moniteur d'indice, le niveau, les trois
boutons d'action et les conduites à tenir. L'étape 2 envoie le signalement ;
en cas d'échec elle reste affichée avec « Réessayer », et aucun niveau n'est
montré.

Le cœur, le tracé et le moniteur sont dessinés avec `CustomPainter`
(`features/reports/presentation/widgets/`), sans dépendance graphique, et se
figent quand le système demande de réduire les animations.

**L'indice de vigilance n'est pas au contrat.** `POST /reports` ne renvoie que
`vigilance_level` et `orientation`. Le client lit un champ facultatif
`vigilance_index` (0 à 100) s'il arrive ; sinon le moniteur affiche « — »
plutôt qu'un chiffre inventé. Le mode simulation en fournit un pour la
démonstration. À ajouter au contrat si l'indice doit être affiché en
production.

Le numéro des secours n'est pas écrit dans le code : il se fournit au
lancement, une fois validé.

```sh
flutter run --dart-define=VIGIE_EMERGENCY_NUMBER=<numéro validé>
```

Sans ce paramètre, le bouton reste affiché au niveau élevé mais ne compose
rien.

## Carte citoyenne

L'écran `/citizen/map`, atteint par le raccourci « Carte » de l'accueil,
affiche le fond OpenStreetMap, les frontières administratives (facultatives,
voir `frontend/assets/geo/README.md`) et une couche de vigilance par localité.
Le code est séparé en modules : modèles (`features/map/data/map_models.dart`),
service isolé (`map_repository.dart`), couche GeoJSON, légende, fiche de
localité et écran.

Points à trancher avec l'équipe :

- **La route n'existe pas.** Le client appelle `GET /api/v1/public/map/localities`,
  un chemin pressenti. Le contrat ne décrit aujourd'hui que `GET /map/localities`,
  en bonus et réservé au superviseur. Exposer des données agrégées aux citoyens
  est une décision produit à valider ; d'ici là, la carte tourne sur le jeu de
  démonstration.
- **Tuiles OpenStreetMap.** Les serveurs publics d'OSM ne sont pas prévus pour
  un usage de production ; l'attribution est affichée et un `User-Agent` est
  déclaré, mais un hébergement de tuiles propre sera nécessaire au-delà de la
  démonstration.
- **Pas de géolocalisation.** La maquette promet « Votre position GPS n'est
  jamais utilisée » (planche 1) et les paramètres répètent que seule la
  localité est enregistrée. Le bouton « me localiser » n'a donc pas été ajouté :
  il contredirait cette promesse. L'écran propose à la place de recentrer sur
  la localité déjà choisie, sans GPS.
- Aucun signalement individuel, aucune alerte non validée et aucun niveau
  inventé n'apparaissent : une localité sans donnée affiche « Aucune
  information sanitaire disponible ».

## Risques et décisions ouvertes

- Les chemins et structures API consultés sont des propositions, non des
  contrats déployés; vérifier les OpenAPI des services avant d'intégrer chaque
  fonctionnalité.
- Le client mobile est anonyme et ne stocke/transmet aucun JWT. Les routes
  publiques doivent rester sans authentification; toute évolution vers un
  client professionnel nécessitera une séparation explicite.
- Les règles d'orientation, questions de gravité et contenus de prévention ne
  sont pas validés. Aucune règle médicale n'est implémentée dans ce socle.
- Les URL `localhost` conviennent au simulateur iOS, mais pas à un téléphone
  physique; utiliser les adresses accessibles depuis l'appareil.
- Le SDK Flutter n'était pas disponible pendant l'initialisation; analyse,
  tests et compilation restent à exécuter dans un environnement Flutter.
- **Signes hors référentiel.** L'étape 1 n'affiche que les syndromes renvoyés
  par `GET /syndromes`. Pour qu'un citoyen puisse signaler autre chose, le
  référentiel du service doit contenir une entrée dédiée (« Autre signe ») :
  le client n'invente pas de `syndrome_id`. Le mode simulation en propose une
  pour montrer le parcours.
- **Plusieurs tranches d'âge.** L'étape 1 permet d'en cocher plusieurs, un
  foyer pouvant mêler enfants et adultes. `POST /reports` n'accepte qu'un seul
  `age_group` : c'est la tranche la plus jeune qui part, les autres restent
  dans l'appareil. À arbitrer : passer le champ en liste côté contrat.
- **Questions de gravité.** Elles viennent de `GET /orientation/rules` ; le
  client affiche ce que le serveur envoie. Le référentiel de démonstration en
  propose trois (respiration, faiblesse, convulsions).
- **Description libre.** Les étapes 1 et 2 offrent le même champ de texte.
  Le texte reste dans l'appareil : `POST /reports` n'a pas de champ pour un
  texte libre, et l'anonymat impose d'abord de décider comment écarter les
  données personnelles (nom, téléphone) avant de l'envoyer. À arbitrer avec
  l'équipe backend : ajouter un champ facultatif au contrat, ou retirer la
  saisie.

## Intégration backend — réponse de l'équipe des services (6 décembre 2026)

L'équipe backend a audité le document [PROMPT_BACKEND_ASC.md](PROMPT_BACKEND_ASC.md)
et répondu. Le client a été aligné sur ses réponses ; ce qui suit résume l'état
réel de l'intégration.

### Adresses

Les deux services sont déployés en ligne, et ce sont les **valeurs par
défaut** de l'application depuis le 6 décembre 2026 : aucun `--dart-define`
n'est nécessaire.

| Service | Variable | Valeur |
|---|---|---|
| Auth — connexion agent et référentiels | `AUTH_API_BASE_URL` | `https://vigie-ci.onrender.com/api/v1` |
| Surveillance — écriture en base | `SURVEILLANCE_API_BASE_URL` | `https://vigie-ci-1.onrender.com/api/v1` |

État relevé le 6 décembre 2026 à 03h30 :

| Route | Résultat |
|---|---|
| `GET auth/syndromes`, `localities`, `districts` | 200 |
| `POST auth/login` | fonctionne (401 sur mauvais mot de passe) |
| `GET /health` (Surveillance) | 200 |
| `GET orientation/rules` | 200, mais `questions: []` — en-tête `x-orientation-status: pending_validation` |
| `GET prevention/messages` | 200, mais `items: []` pour Bouaké |
| `POST reports` | **503**, `SERVICE_UNAVAILABLE`, aucune insertion |

Le service tourne en mode *validation en attente* : il ne publie aucune
question de gravité et refuse d'écrire en base. Pour une démonstration
réelle il faut qu'il soit redéployé en `demo_only` (`DEMO-FICTIVE-1`), et
qu'au moins une localité ait des messages de prévention publiés.

```sh
flutter run \
  --dart-define=VIGIE_DEMO=false \
  --dart-define=AUTH_API_BASE_URL=http://<hôte>:8001/api/v1 \
  --dart-define=SURVEILLANCE_API_BASE_URL=http://10.17.214.152:8002/api/v1
```

`localhost` ne fonctionne pas depuis un téléphone physique : il faut l'adresse
LAN du poste qui héberge les services. Pour le build web, les origines
autorisées côté services sont `http://localhost:3000`, `http://127.0.0.1:3000`
et `http://10.17.214.22:3000` : servir l'application sur le **port 3000**, ou
faire ajouter l'origine utilisée.

### Bascule démonstration ↔ services, sans recompiler

Les deux écrans de réglages (citoyen et agent) contiennent une carte
**« Connexion au service »** :

- deux choix : *Démonstration* (données fictives, aucune requête) ou
  *Services réels* ;
- les adresses des services Auth et Surveillance, modifiables à la main ;
- un bouton **Tester la connexion** qui appelle `syndromes` sur Auth et
  `orientation/rules` sur Surveillance et affiche le code renvoyé ;
- un bouton qui applique le choix : l'application repart de l'écran
  d'ouverture et la session en cours est fermée, pour qu'aucune donnée de
  démonstration ne se mélange aux données du service.

C'est prévu pour le jour de la démonstration : on présente en mode simulation,
et si le jury demande à voir l'application branchée pour de vrai, la bascule
prend quelques secondes sur place.

### Ce qui a changé dans le client

- `GET /reports` renvoie une page `{items, total, page, page_size,
  total_pages}`, pas un tableau. Le dépôt lit la page et suit les pages
  suivantes (8 pages de 100 au maximum) pour alimenter le graphique.
- Filtres réellement acceptés : `source`, `locality_id`, `start_date`,
  `end_date`, `page`, `page_size`. `limit`, `sort` et `status` n'existent pas ;
  le tri `created_at` décroissant est déjà appliqué par le serveur.
- Les six tranches d'âge du service sont proposées (`0-4`, `5-14`, `15-24`,
  `25-44`, `45-64`, `65+`) et le sexe accepte `unspecified`.
- Les questions de gravité sont filtrées sur les `syndrome_codes` du syndrome
  choisi ; toutes les clés affichées sont envoyées.
- Les erreurs sont lues au format `{"error": {"code", "message", "details"}}`.
  Un **503** sur `POST /reports` est annoncé comme tel : l'analyse est
  indisponible et **rien n'a été enregistré**.
- Un **404** sur la carte n'est plus présenté comme une panne réseau mais
  comme « le service ne publie pas encore les niveaux par localité ».

### Ce qui reste bloqué

- **Aucune carte agrégée** n'est implémentée (`/map/localities` et
  `/public/map/localities` renvoient 404). L'écran carte reste utilisable en
  mode simulation et affiche un message explicite sinon.
- **Pas d'état de traitement** sur un signalement. Les compteurs « En attente »
  et « Traités » affichent « — » dès que le service répond. Le mode simulation
  en pose un pour montrer la carte complète.
- **Pas d'indice 0–100**, ni par signalement ni par localité : le moniteur
  affiche « — ».
- **`GET /alerts` est réservé au superviseur** (403 pour un ASC) : la cloche
  ouvre les messages de prévention prioritaires de la zone.
- **« Autre signe » n'est pas supporté** par l'orientation du service. Le
  client n'affiche que les syndromes renvoyés par `GET /syndromes` : la tuile
  disparaît d'elle-même hors mode simulation.
- **Périmètre de la liste** : le service renvoie les signalements de **toute la
  localité**, pas seulement ceux de l'agent connecté. Les écrans disent donc
  « Activité de la zone » et « Signalements de la zone ».
- **Backend-1** (auth et référentiels) n'a pas été joint : sans son URL ni son
  compte ASC fictif, le parcours professionnel ne peut pas être recetté.
- Le service tourne en mode `demo_only` (`DEMO-FICTIVE-1`) : les données sont
  fictives et le mode normal renvoie 503. `VIGIE_DEMO=false` active le réseau,
  pas une validation clinique.

## Mode hors ligne de l'espace agent

Un ASC en tournée perd le réseau. Ce qu'il saisit ne doit pas être perdu, et
il ne doit jamais croire qu'un signalement est parti alors qu'il dort encore
sur le téléphone.

### Ce qui fonctionne

1. L'agent se connecte quand il a du réseau. La session est vérifiée par le
   serveur, comme avant.
2. Le réseau tombe. Il remplit un signalement et valide.
3. L'envoi échoue au niveau réseau : le signalement est écrit sur le
   téléphone, en entier, et l'écran **« Enregistré sur cet appareil »**
   s'affiche — pas l'écran de vigilance, puisqu'aucun niveau n'a été calculé.
4. L'accueil et la liste affichent un bandeau « N signalements en attente
   d'envoi », avec un bouton **Envoyer**.
5. La file repart toute seule : au démarrage de l'application, au retour au
   premier plan, après une connexion réussie, et toutes les 30 secondes tant
   qu'il reste quelque chose.
6. Un signalement ne passe à « transmis » qu'après la réponse du serveur.
7. Rien n'est perdu à la fermeture de l'application : la file est relue au
   démarrage suivant.

### Choix techniques

- **Pas de nouveau greffon natif.** À quelques heures du gel, ajouter
  `connectivity_plus`, `flutter_secure_storage` ou `drift` aurait mis en jeu
  la compilation iOS et Android. `path_provider` et `uuid` étaient déjà liés.
- **Fichier JSON plutôt que SQLite** (`lib/core/offline/local_store.dart`) :
  la file contient quelques dizaines d'entrées. Écriture par fichier
  temporaire puis renommage, pour qu'une coupure ne laisse jamais un fichier
  à moitié écrit.
- **Détection du réseau par la tentative elle-même.** `connectivity_plus`
  dirait qu'un Wi-Fi est associé, pas que le serveur répond. Chaque essai
  vaut sondage ; l'attente double à chaque échec, de 30 secondes à 10 minutes.
- **Clé d'idempotence en en-tête** `Idempotency-Key`, valant l'identifiant
  local du signalement. Un serveur qui ne la connaît pas l'ignore ; un corps
  de requête enrichi, lui, aurait risqué un 422.
- **Un signalement ne part que sous le compte qui l'a saisi** : chaque entrée
  retient son `owner_id`, et la synchronisation saute celles des autres.
- **Aucun niveau de vigilance n'est calculé sur le téléphone.** L'aperçu de
  la saisie reste un aperçu ; le niveau vient du serveur, à la réception.

### Ce qui reste à faire côté backend

**Honorer l'en-tête `Idempotency-Key` sur `POST /reports`.** C'est la seule
demande, et elle est importante : si le serveur reçoit un signalement mais
que la réponse se perd en route, le téléphone réessaiera. Sans idempotence,
cela crée un doublon. Le comportement attendu : mémoriser la clé avec le
signalement créé et, pour une clé déjà vue, renvoyer le même résultat au lieu
d'en créer un second.

### Limites assumées

- **Le jeton n'est pas écrit sur le disque.** Sans stockage sécurisé
  (`flutter_secure_storage`), poser un JWT en clair dans le bac à sable de
  l'application était un recul de sécurité inacceptable pour des données de
  santé. Conséquence : si l'application est fermée puis rouverte, l'agent doit
  se reconnecter pour que la file reparte. Les signalements, eux, sont bien
  conservés. La levée de cette limite tient en une dépendance et une heure de
  travail.
- **Pas de reprise en tâche de fond.** L'envoi se fait quand l'application
  est ouverte ou revient au premier plan. iOS et Android limitent fortement
  l'exécution différée ; promettre mieux serait mentir.
- **Les fichiers locaux ne sont pas chiffrés au repos.** Ils sont dans le bac
  à sable de l'application, invisibles des autres applications, mais lisibles
  sur un appareil déverrouillé et rooté. Pour un déploiement réel, chiffrer
  la file ou passer par un stockage sécurisé.
- **L'espace citoyen reste en ligne uniquement.** Le parcours anonyme n'a pas
  de session : une file y poserait la question de l'identité de l'envoyeur,
  qui n'est pas tranchée.
- **Les listes et la carte ne sont pas mises en cache** : hors ligne, elles
  affichent leur état « service indisponible ». Seule la saisie fonctionne.

### Démonstration

Les réglages contiennent, en mode simulation, un interrupteur **« Simuler une
coupure réseau »** : il permet de montrer tout le parcours hors ligne sans
toucher au Wi-Fi de l'appareil.
