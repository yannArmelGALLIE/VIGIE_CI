# VIGIE CI

**Plateforme communautaire de détection précoce des cas suspects et de sensibilisation sur les pandémies en Côte d'Ivoire.**

Projet de l'équipe **AURIA Nexus** pour le **Hackathon IA — ADUTI Digital Day 2026** (INP-HB, Yamoussoukro), sujet proposé par **DATA354** : *Sujet 1 — Détection des cas et sensibilisation sur les pandémies (« Sentinelle Santé »)*.

> **Cet outil ne pose pas de diagnostic.** Toutes les données de ce dépôt et des services en ligne sont **fictives**. Les règles d'orientation de démonstration ne sont pas validées médicalement.

---



## Sommaire

1. [Accès rapide : adresses et comptes](#1-accès-rapide--adresses-et-comptes)
2. [Architecture et hébergement](#2-architecture-et-hébergement)
3. [Les branches du dépôt](#3-les-branches-du-dépôt)
4. [Scénario de démonstration pas à pas](#4-scénario-de-démonstration-pas-à-pas)
5. [Routes de l'API](#5-routes-de-lapi)
6. [Lancer le projet en local](#6-lancer-le-projet-en-local)
7. [Vérifier que tout fonctionne et dépannage](#7-vérifier-que-tout-fonctionne-et-dépannage)
8. [Exigences couvertes](#8-exigences-couvertes)
9. [Limites connues](#9-limites-connues)
10. [Sécurité et données](#10-sécurité-et-données)
11. [Livrables et équipe](#11-livrables-et-équipe)

---

## 1. Accès rapide : adresses et comptes


### 1.1 Où se trouve chaque partie

| Partie | Adresse | Hébergeur | Branche |
| :--- | :--- | :--- | :--- |
| **Service Auth** (comptes, connexion, référentiels) | https://vigie-ci.onrender.com | Render | `deploy/cloud` |
| **Service Surveillance** (signalements, alertes, tableau de bord, prévention) | https://vigie-ci-1.onrender.com | Render | `feature/backend-2` (fusionnée dans `main`) |
| **Base de données** PostgreSQL `vigie_ci_db` | hôte Neon (privé) | Neon | — |
| **Web superviseur et administrateur** | URL du projet Vercel *(à compléter : `https://<projet>.vercel.app`)* | Vercel | `deploy/cloud` (dossier `web/`) |
| **App mobile ASC** (Android) | fichier APK à installer | — | `deploy/cloud` (dossier `mobile/`) |
| **App mobile citoyen + agent** (Flutter) | lancée avec Flutter (Android, iOS, navigateur) | — | `mobile_vigie_ci` (dossier `frontend/`) |

La documentation interactive du service Surveillance est sur https://vigie-ci-1.onrender.com/docs.

### 1.2 Comptes de démonstration

Lien de l'interface Administrateur et superviseur  : https://vigie-ci.vercel.app/ 

**Mot de passe commun à tous les comptes : `VigieDemo2026!`**

| Interface | Où se connecter | Identifiant | Rôle | Périmètre |
| :--- | :--- | :--- | :--- | :--- |
| Web — administration | site Vercel | `admin_demo` | Administrateur | Tous les districts : comptes, districts, localités, syndromes |
| Web — supervision | site Vercel | `supervisor_demo` | Superviseur | District **Gbêkê** |
| Web — supervision | site Vercel | `supervisor_korhogo_demo` | Superviseur | District **Poro** (sert à montrer qu'un superviseur ne voit que son district) |
| App mobile ASC (APK) ou espace agent de l'app Flutter | téléphone | `asc_demo` | ASC | Gbêkê / **Bouaké** |
| App mobile ASC (APK) ou espace agent de l'app Flutter | téléphone | `asc_demo2` | ASC | Gbêkê / **Bouaké** |
| App Flutter — espace citoyen | téléphone | *aucun compte* | Citoyen | Choisit sa localité, signale anonymement |

Ce qu'il faut savoir sur les connexions :
- Le **web refuse les ASC** (il leur demande d'utiliser l'application mobile) et **l'app ASC refuse les superviseurs et administrateurs**.
- Le jeton de connexion dure **60 minutes** ; après, il faut se reconnecter.
- Après **5 mauvais mots de passe en 5 minutes** pour un même identifiant, la connexion est bloquée 5 minutes (réponse 429).
- Les services Render gratuits **s'endorment** après environ 15 minutes sans visite : la première connexion peut prendre jusqu'à une minute. Ce n'est pas une panne.

### 1.3 Référentiels présents dans la base

| District | Localités |
| :--- | :--- |
| **Gbêkê** | Botro, Bouaké, Béoumi, Sakassou, Tiebissou |
| **Poro** | Dikodougou, Korhogo, M'Bengué, Sinématiali |

Syndromes suivis : **Diarrhée aiguë** (`acute_diarrhea`), **Fièvre et toux** (`fever_cough`), **Fièvre seule** (`fever_only`), **Fièvre avec éruption** (`fever_rash`).

---

## 2. Architecture et hébergement

```
  App Flutter (citoyen + agent)      App mobile ASC (APK, Expo)      Web superviseur / admin (Vercel)
              │                                 │                                 │
              └───────────────┬─────────────────┴───────────────┬─────────────────┘
                              │ connexion, référentiels          │ signalements, alertes,
                              ▼                                  ▼ tableau de bord, prévention
                 Service Auth (Render)  ── clé publique JWT ──►  Service Surveillance (Render)
                 Node.js / Express                               Python / FastAPI
                 schéma identity                                 schéma surveillance
                              │                                  │
                              └──────────────┬───────────────────┘
                                             ▼
                                PostgreSQL vigie_ci_db (Neon)
```

| Brique | Technologie | Rôle |
| :--- | :--- | :--- |
| Service Auth | Node.js 20+, Express, `pg`, argon2id, JWT RS256, zod | Comptes, rôles, connexion, districts, localités (avec coordonnées), syndromes. Seul à détenir la clé **privée** qui signe les jetons. |
| Service Surveillance | Python, FastAPI, SQLAlchemy, Alembic | Signalements, règles d'orientation, détection des alertes, tableau de bord, messages de prévention. Vérifie les jetons avec la clé **publique** d'Auth. |
| Base | PostgreSQL (Neon) | Une base, deux schémas : `identity` (Auth) et `surveillance` (Surveillance). Chaque service a son propre rôle PostgreSQL (`vigie_auth`, `vigie_surveillance`) et ne peut pas écrire dans le schéma de l'autre. |
| Web | React 19, Vite, TypeScript, Leaflet (OpenStreetMap) | Interfaces superviseur et administrateur. |
| App ASC | Expo (React Native), TypeScript | Saisie terrain des ASC, hors connexion possible. |
| App citoyen + agent | Flutter (Dart) | Parcours citoyen anonyme et espace agent. |

**Jeton de connexion** : émis par Auth (`iss` = `vigie-ci-auth`, `aud` = `vigie-ci-api`, algorithme RS256, 60 min). Il contient l'identifiant, le rôle, le district et la localité. Les deux services vérifient les droits côté serveur à chaque requête.

---

## 3. Les branches du dépôt

| Branche | Contenu | Hébergée où | État |
| :--- | :--- | :--- | :--- |
| `main` | Branche de référence : ce README et le service Surveillance (fusion de `feature/backend-2`) | — | Ne contient pas encore Auth, le web ni l'app ASC : à fusionner depuis `deploy/cloud` |
| `feature/backend-2` | Service Surveillance (FastAPI) | Render : `vigie-ci-1.onrender.com` | En ligne |
| `feat/auth-asc-admin-sup` | Service Auth, web superviseur/admin, app ASC — **version réseau local** | Aucune (PC de l'équipe) | Remplacée par `deploy/cloud` |
| `deploy/cloud` | Même code que la branche précédente, **adapté au cloud** et enrichi | Auth sur Render, web sur Vercel, base sur Neon | **Branche à jour** pour Auth, le web et l'app ASC |
| `mobile_vigie_ci` | App Flutter citoyen + agent | Aucune (lancée avec Flutter) | Branchée sur les deux services en ligne |

### 3.1 `main`

Branche de référence du dépôt. Elle contient :
- ce README ;
- `services/surveillance/`, arrivé par la *pull request* n° 1 (`feature/backend-2`).

Pour qu'elle contienne tout le projet, il reste à y fusionner `deploy/cloud` (Auth, web, app ASC, contrats d'API) et, si l'équipe le souhaite, `mobile_vigie_ci`.

### 3.2 `feature/backend-2` — service Surveillance

**Ce qu'elle fait** : tout ce qui concerne les signalements et leur exploitation.
- Reçoit les signalements des citoyens (sans compte) et des ASC (avec jeton) : `POST /api/v1/reports`.
- Publie les **règles d'orientation** (questions de gravité, niveaux, conduite à tenir) et calcule le niveau de vigilance de chaque signalement.
- **Détecte les alertes** par couple (localité, syndrome) : alerte si le nombre de signalements des 7 derniers jours atteint au moins `max(minimum, moyenne de référence × multiplicateur)`. Réglages par défaut : fenêtre 7 jours, 4 périodes de référence, multiplicateur 2, minimum 5.
- Gère le cycle de vie des alertes (en attente → validée ou rejetée, validée → clôturée) avec historique et commentaire.
- Fournit les chiffres du **tableau de bord** et les **messages de prévention** (gestion par le superviseur, lecture publique par localité).

**Hébergement** : Render, `https://vigie-ci-1.onrender.com`, base Neon.
- Démarrage en mode démonstration : `python -m scripts.run_orientation_demo --cloud-demo --confirm-fictitious-data` (règles fictives `DEMO-FICTIVE-2`).
- Jeu de données fictif (P-O8) : `python -m scripts.seed_reports --apply --seed 42 --count 400` (400 signalements sur 45 jours, foyer Bouaké / diarrhée aiguë sur les 7 derniers jours). Commencer par `--dry-run`.
- `DETECTION_AUTO_ENABLED=false` : **la détection ne tourne pas toute seule**. Il faut la lancer depuis le web (bouton « Lancer la détection ») ou via `POST /api/v1/alerts/evaluate`.
- Détails, tests et diagnostic Render/Neon : [`services/surveillance/README.md`](services/surveillance/README.md) et `services/surveillance/docs/RENDER_NEON_DIAGNOSTICS.md`.

**Variables d'environnement** (noms seulement) : `SURVEILLANCE_DATABASE_URL`, `DB_CONNECT_TIMEOUT` (mettre 20 avec Neon), `CORS_ORIGINS`, `JWT_ISSUER`, `JWT_AUDIENCE`, `JWT_PUBLIC_KEY_PATH`, `DETECTION_AUTO_ENABLED`, `DETECTION_POLL_SECONDS`.

### 3.3 `feat/auth-asc-admin-sup` — version réseau local

Première version complète d'Auth, du web et de l'app ASC, prévue pour tourner **sur les PC de l'équipe** :
- Auth sur le port 8001, Surveillance sur 8002, web sur 3000, PostgreSQL local sur 5432 ;
- les apps utilisent les adresses IP du réseau local.

Elle sert d'historique. Toute la suite du travail est sur `deploy/cloud`.

### 3.4 `deploy/cloud` — Auth, web et app ASC en ligne

**Ce qu'elle contient** :

| Dossier | Contenu |
| :--- | :--- |
| `services/auth/` | Service Auth (Node.js) |
| `web/` | Web superviseur et administrateur (React) |
| `mobile/` | App mobile ASC (Expo) |
| `API_CONTRACT.md`, `AUTH_CONTRACT.md`, `DATABASE_SCHEMA.md`, `openapi_surveillance.json` | Contrats communs entre les équipes |
| `vercel.json`, `web/vercel.json` | Réécriture vers `index.html` pour que Vercel ne réponde plus 404 quand on actualise une page |

**Ce qu'elle a changé par rapport à la version réseau local** :
- adresses par défaut : `https://vigie-ci.onrender.com` (Auth) et `https://vigie-ci-1.onrender.com` (Surveillance) ;
- base Neon (`sslmode=require`), CORS ouvert (`*`) sur Auth, les routes restant protégées par jeton ;
- app ASC : attente de 60 s et réveil des serveurs à l'ouverture de l'écran de connexion ;
- web : période du foyer mise en avant sur les alertes, liste des alertes sur « Toutes » avec un compteur par statut, bouton « Lancer la détection », libellés des réponses de gravité, bouton de suppression des messages.

#### Service Auth (`services/auth/`)

- **Hébergement** : Render, `https://vigie-ci.onrender.com`. Root Directory `services/auth`, Build `npm ci`, Start `npm start`.
- **Variables d'environnement** (noms seulement, voir `services/auth/.env.example`) : `AUTH_DATABASE_URL`, `JWT_ISSUER`, `JWT_AUDIENCE`, `ACCESS_TOKEN_EXPIRE_MINUTES`, `JWT_PRIVATE_KEY_PATH`, `JWT_PUBLIC_KEY_PATH`, `CORS_ORIGINS`, `LOGIN_MAX_ATTEMPTS`, `LOGIN_WINDOW_SECONDS`, `SEED_DEMO_PASSWORD`.
- **Commandes** : `npm run keys` (crée la paire de clés JWT), `npm run migrate` (crée le schéma `identity`), `npm run seed` (référentiels et comptes de démonstration, relançable), `npm test` (31 tests).
- La clé **publique** `keys/jwt_public.pem` est donnée au service Surveillance. La clé **privée** ne quitte jamais le service Auth.

#### Web superviseur et administrateur (`web/`)

- **Hébergement** : Vercel. Root Directory `web` (ou racine du dépôt : un `vercel.json` est présent aux deux endroits), Build `npm run build`, dossier de sortie `dist`.
- **Variables** : `VITE_AUTH_API_URL` et `VITE_SURVEILLANCE_API_URL`. Sans elles, le web utilise les adresses Render.
- **Pages superviseur** :
  - tableau de bord (chiffres clés, courbe sur 30 jours, signalements par localité et par syndrome, carte interactive) ;
  - signalements (filtres, signes de gravité, export CSV) ;
  - alertes (onglets avec compteurs, période du foyer, justification chiffrée, validation, rejet ou clôture avec commentaire, historique) ;
  - réglages des seuils ;
  - messages de prévention (création, publication, archivage, suppression) ;
  - profil.
- **Pages administrateur** : comptes, districts, localités (avec coordonnées), syndromes.
- Les données se rafraîchissent toutes les 15 secondes sans recharger la page, avec une notification « Nouveau signalement reçu » ou « Nouvelle alerte à examiner ».

#### App mobile ASC (`mobile/`)

- **Installation** : APK Android à installer sur le téléphone (désinstaller d'abord l'ancienne version). Ou bien `npx expo start` avec Expo Go.
- **Construire l'APK** :
  ```powershell
  cd mobile
  npx expo prebuild --platform android
  $env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
  $env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
  cd android
  .\gradlew.bat assembleRelease '-PreactNativeArchitectures=arm64-v8a,armeabi-v7a'
  ```
  Résultat : `mobile/android/app/build/outputs/apk/release/app-release.apk`. Sous Windows, si la compilation échoue sur un chemin trop long, remplacer `ninja.exe` du SDK (`cmake\<version>\bin`) par une version 1.12 ou plus récente.
- **Fonctions** : connexion ASC, formulaire de signalement avec questions de gravité, niveau de vigilance et conduite à tenir, liste « Mes signalements », messages de prévention de la localité (priorité aux messages liés à une alerte, cartes de taille fixe avec défilement), **mode hors connexion** (signalements gardés sur le téléphone puis envoyés au retour du réseau), lecture à voix haute.
- **Variables** (facultatives) : `EXPO_PUBLIC_AUTH_URL`, `EXPO_PUBLIC_SURVEILLANCE_URL`.

### 3.5 `mobile_vigie_ci` — app Flutter citoyen + agent

**Ce qu'elle fait** :
- **Espace citoyen, sans compte** : choix de la localité, signalement anonyme, niveau de vigilance et conduite à tenir renvoyés par le serveur, fil des messages de prévention avec la mention « Alerte dans votre zone », carte des localités, cloche des nouveaux messages.
- **Espace agent (ASC)** : connexion avec `asc_demo` / `VigieDemo2026!`, saisie de signalements, **file hors connexion** (renvoi automatique, clé `Idempotency-Key` contre les doublons).
- **Mode simulation** intégré pour naviguer sans serveur.

**Hébergement** : aucun. Les adresses Render sont les valeurs par défaut.

```sh
cd frontend
flutter pub get
flutter run --dart-define=VIGIE_DEMO=false   # avec les services en ligne
flutter run                                   # en mode simulation
```

Détails : `README.md` et `ROADMAP.md` de la branche.

---

## 4. Scénario de démonstration pas à pas

<<<<<<< HEAD
* **Journal d'utilisation de l'IA :** Disponible à la racine du dépôt dans [`JOURNAL_IA.md`](./JOURNAL_IA.md).
* **Fiche de synthèse (1 page) :** Présente les choix d'architecture, les exigences `O` et `B` couvertes et les limites connues du prototype.
* **Équipe AURIA Nexus :**
  * **Chef d'équipe :** `[Nom et Prénom]`
  * **Membre 2 :** `[Nom et Prénom]`
  * **Membre 3 :** `[Nom et Prénom]`

---

## 11. Organisation du dépôt — les branches

Le projet est réparti en cinq branches, une par périmètre d'équipe. Chacune
a sa racine propre : ne cherche pas le même contenu partout.

### `main`

Branche d'intégration. Contient le présent README et `services/surveillance`.
Dernière entrée : la fusion de `feature/backend-2`.

C'est ici que converge le travail validé. Elle ne contient pas encore
l'application mobile ni les interfaces web.

### `feature/backend-2` — service Surveillance

```
services/surveillance
```

Le service qui écrit en base : signalements, règles d'orientation, messages
de prévention, alertes et tableau de bord. Déployé sur
`https://vigie-ci-1.onrender.com`, en mode démonstration fictive
(`DEMO-FICTIVE-2`).

Points d'entrée utiles : `GET /health`, `GET /docs`, `GET /openapi.json`.

### `feat/auth-asc-admin-sup` — service Auth et interfaces web

```
services/   web/   mobile/   + les contrats et le guide technique
```

Le service d'authentification et les référentiels publics — syndromes,
localités, districts — déployés sur `https://vigie-ci.onrender.com`. Ainsi
que les interfaces superviseur et administrateur.

C'est aussi la branche qui porte la documentation de référence :
`API_CONTRACT.md`, `AUTH_CONTRACT.md`, `DATABASE_SCHEMA.md`,
`openapi_surveillance.json` et le guide technique.

### `deploy/cloud` — déploiement

Reprend le contenu de la précédente en y ajoutant la configuration de mise
en ligne : `vercel.json`, variables d'environnement d'exemple. C'est de là
que part l'interface superviseur, hébergée sur
`https://vigie-ci.vercel.app`.

### `mobile_vigie_ci` — application mobile Flutter

```
frontend/
```

L'application du citoyen et de l'agent de santé communautaire. Android, iOS
et web installable en PWA.

Deux espaces strictement étanches : aucune URL de l'un n'est servie pendant
une session de l'autre, et des tests le vérifient dans les deux sens.

- **Citoyen**, sans compte et anonyme : choix de la localité, signalement en
  deux étapes, écran de vigilance, carte sanitaire, conseils de prévention,
  assistant anti-rumeurs qui ne répond qu'à partir des messages publiés.
- **Agent**, sur compte : connexion, accueil avec l'activité réelle de sa
  zone, signalement professionnel, liste et fiche des signalements, carte,
  prévention, profil et réglages.

Principes tenus de bout en bout : le serveur décide seul du niveau de
vigilance, aucune donnée absente n'est remplacée par une valeur inventée, et
un signalement n'est annoncé comme transmis qu'après confirmation du
serveur. Mode hors ligne pour l'agent : file persistante, reprise
automatique, clé d'idempotence.

96 tests, `flutter analyze` sans avertissement.

### Services en ligne

| Service | Adresse | Branche |
|---|---|---|
| Auth — connexion et référentiels | `https://vigie-ci.onrender.com/api/v1` | `feat/auth-asc-admin-sup` |
| Surveillance — écriture en base | `https://vigie-ci-1.onrender.com/api/v1` | `feature/backend-2` |
| Interface superviseur | `https://vigie-ci.vercel.app` | `deploy/cloud` |

Ces deux adresses sont les valeurs par défaut de l'application mobile :
aucune configuration n'est nécessaire au lancement.
=======
Durée : moins de 3 minutes. Avant de commencer, ouvrir https://vigie-ci.onrender.com/health et https://vigie-ci-1.onrender.com/health pour réveiller les serveurs.

1. **Signalement** — sur le téléphone, un citoyen (app Flutter, sans compte) ou un ASC (`asc_demo`) signale un cas à Bouaké. Il reçoit tout de suite son niveau de vigilance, la conduite à tenir et la mention « Cet outil ne pose pas de diagnostic ».
2. **Réception** — sur le web, `supervisor_demo` voit le signalement arriver sur le tableau de bord (rafraîchissement automatique, notification).
3. **Détection** — page **Alertes** → **Lancer la détection**. L'alerte du foyer injecté apparaît avec sa justification : « Foyer observé du … au … », nombre de cas récents, moyenne de référence, seuil, hausse.
4. **Validation et diffusion** — valider l'alerte avec un commentaire, puis cliquer **Rédiger un message** et publier un message de prévention pour Bouaké.
5. **Réception citoyenne** — dans l'app, à Bouaké, le message apparaît en tête du fil avec « Alerte dans votre zone ».
6. **Réglage en direct** — page **Réglages** : changer le multiplicateur ou le minimum, relancer la détection, observer le résultat.

---

## 5. Routes de l'API

Toutes les routes commencent par `/api/v1`. Les erreurs ont toujours la forme `{"error":{"code","message","details"}}`.

### Service Auth — `https://vigie-ci.onrender.com`

| Méthode et route | Accès | Usage |
| :--- | :--- | :--- |
| `POST /auth/login` | public | Corps JSON strict `{"username","password"}`. Réponse : `access_token`, `token_type`, `expires_in`, `user` |
| `GET /auth/me` | jeton | Utilisateur connecté |
| `GET /districts`, `GET /localities`, `GET /syndromes` | public | Référentiels (filtre `district_id` sur les localités) |
| `POST`, `PATCH /districts`, `/localities`, `/syndromes` | admin | Gestion des référentiels |
| `GET`, `POST /users`, `PATCH /users/{id}` | admin | Gestion des comptes |
| `GET /health` (sans `/api/v1`) | public | État du service |

### Service Surveillance — `https://vigie-ci-1.onrender.com`

| Méthode et route | Accès | Usage |
| :--- | :--- | :--- |
| `GET /orientation/rules` | public | Questions de gravité, niveaux, règles, avertissement |
| `POST /reports` | public (citoyen) ou ASC | Envoi d'un signalement (refusé en 503 tant qu'aucune orientation n'est approuvée) |
| `GET /reports`, `GET /reports/{id}` | jeton | Liste et détail des signalements |
| `GET /prevention/messages?locality_id=…` | public | Messages publiés d'une localité |
| `GET`, `POST /management/messages`, `PATCH /management/messages/{id}` | superviseur | Gestion des messages |
| `GET /alerts`, `GET /alerts/{id}`, `GET /alerts/{id}/history` | superviseur | Alertes de son district |
| `PATCH /alerts/{id}/status` | superviseur | Valider, rejeter, clôturer (avec commentaire) |
| `POST /alerts/evaluate` | superviseur | Lancer la détection sur son district |
| `GET`, `PUT /alert-settings` | superviseur | Seuils de détection |
| `GET /dashboard/summary`, `/timeseries`, `/localities`, `/syndromes` | superviseur | Chiffres du tableau de bord |
| `GET /health` (sans `/api/v1`) | public | État du service et de sa base |

Contrat complet : `openapi_surveillance.json` et `API_CONTRACT.md` (branche `deploy/cloud`).

---

## 6. Lancer le projet en local

Prérequis : Node.js 20+, Python 3.11+, PostgreSQL 15+ (ou une base Neon), Android Studio pour l'APK, Flutter pour l'app citoyen.

```bash
# 1. Récupérer le code complet
git clone <URL_DU_DEPOT>
cd VIGIE_CI
git checkout deploy/cloud          # Auth, web, app ASC
#   (le service Surveillance est sur main / feature/backend-2)

# 2. Service Auth
cd services/auth
cp .env.example .env               # remplir AUTH_DATABASE_URL et SEED_DEMO_PASSWORD
npm ci
npm run keys                       # seulement la première fois
npm run migrate                    # seulement sur une base vide
npm run seed
npm start                          # http://localhost:8001

# 3. Web
cd ../../web
cp .env.example .env.local         # adresses des deux services
npm ci
npm run dev                        # http://localhost:3000

# 4. App ASC
cd ../mobile
npm ci
npx expo start                     # scanner le QR code avec Expo Go
```

Pour le service Surveillance, suivre [`services/surveillance/README.md`](services/surveillance/README.md) : environnement Python, `alembic upgrade head`, chargement des règles de démonstration et du jeu de données.

Le rôle `vigie_surveillance` doit pouvoir lire certaines tables d'Auth (`USAGE` sur le schéma `identity`, `SELECT` sur `districts`, `localities`, `syndromes` et la vue `user_access`). Ces droits sont donnés une fois par l'administrateur de la base.

---

## 7. Vérifier que tout fonctionne et dépannage

```bash
curl -s https://vigie-ci.onrender.com/health      # {"status":"ok","service":"auth"}
curl -s https://vigie-ci-1.onrender.com/health    # {"status":"ok","service":"surveillance","database":"available"}
curl -s https://vigie-ci-1.onrender.com/api/v1/orientation/rules   # "questions" ne doit pas être vide
```

| Symptôme | Cause | Solution |
| :--- | :--- | :--- |
| Première connexion très lente, ou « Le serveur met du temps à répondre » | Serveur Render endormi | Attendre et réessayer. Ouvrir `/health` avant une démonstration. |
| « Service temporairement indisponible » à l'envoi d'un signalement | Règles d'orientation vides (`pending-validation-1`) : le service 2 refuse tout signalement | Redémarrer Surveillance en mode démo (`run_orientation_demo --cloud-demo --confirm-fictitious-data`) |
| `/health` de Surveillance en 503 | Le service ne joint pas sa base : certificat SSL introuvable, délai trop court ou mauvais mot de passe | `?sslmode=require` dans l'URL, `DB_CONNECT_TIMEOUT=20`, vérifier le mot de passe `vigie_surveillance` |
| 404 en actualisant une page du web | Vercel ne connaît pas les adresses gérées par React | Vérifier que `vercel.json` est déployé |
| 401 sur toutes les routes Surveillance | Jeton expiré, ou clé publique d'Auth différente de celle du service 2 | Se reconnecter ; redonner `jwt_public.pem` au service 2 |
| 403 sur alertes ou tableau de bord | Compte ASC ou admin : ces routes sont réservées au superviseur | Utiliser `supervisor_demo` |
| 422 à la connexion | Corps non conforme (formulaire, champ en trop, `email` au lieu de `username`) | Envoyer exactement `{"username","password"}` en JSON |
| 429 à la connexion | 5 échecs en 5 minutes | Attendre 5 minutes |
| Aucune alerte créée par la détection | Aucun couple localité–syndrome ne franchit le seuil | Compléter le jeu de données (foyer concentré sur un couple), puis relancer la détection |
| Une alerte « disparaît » | Elle a changé de statut | Onglet **Toutes** ou **Validée** |
| L'app ASC pointe vers une ancienne adresse | APK construit avant le passage au cloud | Reconstruire et réinstaller l'APK |

---

## 8. Exigences couvertes

| Code | Exigence | Où |
| :--- | :--- | :--- |
| P-O1 | Formulaire de signalement en moins d'une minute | App ASC, app Flutter |
| P-O2 | Niveau de vigilance, conduite à tenir, « Cet outil ne pose pas de diagnostic », règles consultables | Surveillance (`/orientation/rules`), apps mobiles |
| P-O3 | Tableau de bord : par localité, courbe 30 jours, filtres syndrome, période, localité | Web superviseur |
| P-O4 | Détection d'alerte paramétrable, justification chiffrée | Surveillance, pages Alertes et Réglages |
| P-O5 | Valider, rejeter, clôturer avec commentaire ; historique | Web superviseur |
| P-O6 | Messages de prévention ciblés, « Alerte dans votre zone » en tête | Web superviseur, apps mobiles |
| P-O7 | Comptes, rôles, droits vérifiés côté serveur | Auth et Surveillance |
| P-O8 | Au moins 300 signalements fictifs sur 45 jours et 8 localités, foyer injecté | `scripts/seed_reports.py` (Surveillance) |
| P-B1 | Lecture à voix haute des messages et de l'orientation | App ASC |
| P-B3 | Hors connexion avec synchronisation | App ASC, app Flutter (espace agent) |
| P-B5 | Carte interactive colorée selon l'alerte | Web superviseur (Leaflet + OpenStreetMap, sans clé) |
| P-B6 | Export CSV des signalements, impression / PDF du tableau de bord | Web superviseur |

Non réalisés : P-B2 (assistant anti-rumeurs) et P-B4 (canal SMS/USSD simulé).

---

## 9. Limites connues

- **Règles d'orientation fictives** : le mode démo (`DEMO-FICTIVE-2`) n'est pas validé médicalement. Sans lui, le service refuse tout signalement.
- **Un seul syndrome par signalement** : c'est le contrat actuel de `POST /reports`.
- **Pas de suppression définitive des messages** : le service Surveillance ne propose pas `DELETE /management/messages/{id}`. Le bouton du web affiche un message clair tant que la route n'existe pas.
- **Pas de carte publique** : la carte du web utilise des routes réservées au superviseur. Une route publique `GET /api/v1/public/map/localities` est proposée au service Surveillance.
- **Détection manuelle** : `DETECTION_AUTO_ENABLED=false`, il faut lancer la détection après l'arrivée de données.
- **Fond de carte** : les tuiles OpenStreetMap demandent Internet.
- **Hébergement gratuit** : mise en veille des serveurs Render.
- **Positions des localités** approximatives (référentiel de démonstration).

---

## 10. Sécurité et données

- **Aucune donnée personnelle réelle.** Le citoyen ne donne ni nom ni téléphone ; la localité est la précision la plus fine. Tous les comptes sont fictifs (`*_demo`).
- **Mots de passe** hachés en argon2id. Le mot de passe de démonstration `VigieDemo2026!` est public **uniquement** parce que le cahier des charges demande les comptes de démonstration dans le README.
- **Secrets jamais commités** : fichiers `.env`, mots de passe PostgreSQL (`vigie_auth`, `vigie_surveillance`), chaîne de connexion Neon, clé privée JWT (`jwt_private.pem`). Ils sont dans les variables d'environnement de Render ou dans des `.env` exclus par `.gitignore`.
- **Droits** vérifiés côté serveur à chaque requête : rôle, district et localité du jeton. Un superviseur ne voit que son district, un ASC que sa localité.
- **Séparation des services** : chaque service a son rôle PostgreSQL et n'écrit que dans son schéma.
- **Prudence médicale** : aucun diagnostic, aucun médicament. Les messages de prévention sont rédigés ou validés par un superviseur.

---

## 11. Livrables et équipe

- **Journal d'utilisation de l'IA** : `JOURNAL_IA.md` *(à ajouter à la racine)*.
- **Fiche de synthèse (1 page)** : choix d'architecture, exigences couvertes, limites.
- **Guide technique** : `VIGIE_CI_Guide_technique.pdf` (branche `deploy/cloud`).
- **Équipe AURIA Nexus** :
  - Chef d'équipe : `[Nom et Prénom]`
  - Membre 2 : `[Nom et Prénom]`
  - Membre 3 : `[Nom et Prénom]`
>>>>>>> 7e4f0cc (Final)
