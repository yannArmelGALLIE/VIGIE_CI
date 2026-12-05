# VIGIE CI — branche `feat/auth-asc-admin-sup`

Plateforme de surveillance communautaire (Hackathon IA ADUTI 2026, sujet 1 « Sentinelle Santé »).
Cette branche contient le **service d'authentification**, l'**espace web superviseur / administrateur**
et l'**application mobile de l'agent de santé communautaire (ASC)**.

> Cet outil ne pose pas de diagnostic. Toutes les données de ce dépôt sont fictives.

---

## 1. Accès rapide : qui se connecte où ?

Mot de passe commun à tous les comptes : **`VigieDemo2026!`**

| Interface | Adresse | Identifiant | Rôle | Rattachement |
|---|---|---|---|---|
| Web — administration | http://localhost:3000 | `admin_demo` | Administrateur | — |
| Web — supervision | http://localhost:3000 | `supervisor_demo` | Superviseur | District **Gbêkê** |
| Web — supervision | http://localhost:3000 | `supervisor_korhogo_demo` | Superviseur | District **Poro** |
| App mobile ASC | APK ou Expo Go | `asc_demo` | ASC | Gbêkê / Bouaké |
| App mobile ASC | APK ou Expo Go | `asc_demo2` | ASC | Gbêkê / Bouaké |

- Le web est réservé aux superviseurs et administrateurs : un **ASC** y voit un message l'invitant à utiliser
  l'app mobile. L'app mobile est réservée aux ASC : un **superviseur ou un admin** y est refusé.
- `supervisor_korhogo_demo` sert à vérifier le cloisonnement : il ne voit **pas** les signalements du district Gbêkê.
- Ce sont des comptes de démonstration. Pour un usage réel, créer de vrais comptes depuis
  *Web → Comptes* avec `admin_demo`, puis désactiver les comptes `*_demo`.

Référentiels présents dans la base `vigie_ci_demo` :

| District | Localités |
|---|---|
| Gbêkê | Botro, Bouaké, Béoumi, Sakassou |
| Poro | Dikodougou, Korhogo, M’Bengué, Sinématiali |

Syndromes : Fièvre avec éruption (`fever_rash`), Fièvre et toux (`fever_cough`), Diarrhée aiguë (`acute_diarrhea`), Fièvre seule (`fever_only`).

---

## 2. Architecture et réseau

| Élément | Machine | Adresse | Dans ce dépôt |
|---|---|---|---|
| Service 1 — Auth (Node.js) | PC de développement `10.17.214.22` | port **8001** | `services/auth/` |
| Web superviseur / admin (React) | PC de développement | port **3000** | `web/` |
| App mobile ASC (Expo) | téléphone Android | — | `mobile/` |
| Service 2 — Surveillance (FastAPI) | PC `10.17.214.152` | port **8002** | non (autre équipe) |
| PostgreSQL (base `vigie_ci_demo`) | PC `10.17.214.152` | port **5432** | — |

- Le web appelle Auth via `http://localhost:8001` et la Surveillance via `http://10.17.214.152:8002`.
- Le téléphone appelle Auth via `http://10.17.214.22:8001` (IP du PC) et la Surveillance via `http://10.17.214.152:8002`.
  Il doit être sur le **même Wi-Fi** que les deux PC.
- Une seule base PostgreSQL est partagée : le schéma `identity` appartient au service Auth (compte `vigie_auth`),
  le schéma `surveillance` au service 2 (compte `vigie_surveillance`). Voir `DATABASE_SCHEMA.md`.
- Contrats : `AUTH_CONTRACT.md`, `API_CONTRACT.md` et `openapi_surveillance.json` (routes du service 2).

---

## 3. Installation et lancement

Prérequis : Node.js 20+, accès réseau au PC `10.17.214.152` (ports 5432 et 8002).

### 3.1 Service Auth (port 8001)

```bash
cd services/auth
cp .env.example .env     # puis renseigner les valeurs (voir 3.4)
npm install
npm start                # http://localhost:8001/health → {"status":"ok","service":"auth"}
```

Première installation sur une **base vide** uniquement :

```bash
npm run keys             # génère keys/jwt_private.pem et keys/jwt_public.pem (non commités)
npm run migrate          # crée le schéma identity
npm run seed             # référentiels + comptes de démonstration (relançable)
```

Puis, avec `vigie_auth` ou `postgres`, autoriser le service 2 à lire les comptes (jamais les mots de passe) :

```sql
GRANT USAGE ON SCHEMA identity TO vigie_surveillance;
GRANT SELECT ON identity.districts, identity.localities, identity.syndromes, identity.user_access TO vigie_surveillance;
GRANT REFERENCES ON identity.districts, identity.localities, identity.syndromes, identity.users TO vigie_surveillance;
```

> La base partagée `vigie_ci_demo` est **déjà prête** (tables, comptes, droits) : il suffit de `npm start`.

Tests (sans base, PostgreSQL émulé en mémoire) : `npm test` → 31 tests.

### 3.2 Web superviseur / administrateur (port 3000)

```bash
cd web
npm install
npm run dev              # http://localhost:3000
```

### 3.3 Application mobile ASC

**Pour tester (Expo Go)** : le PC doit garder `npx expo start` ouvert.

```bash
cd mobile
npm install
npx expo start           # scanner le QR code avec Expo Go (même Wi-Fi)
```

**APK à installer sur les téléphones** (n'a pas besoin du PC Expo) :

```bash
cd mobile
npx expo prebuild --platform android      # une fois, ou après un changement de app.json
cd android
# Windows (PowerShell) :
$env:JAVA_HOME='C:\Program Files\Android\Android Studio\jbr'
$env:ANDROID_HOME="$env:LOCALAPPDATA\Android\Sdk"
.\gradlew.bat assembleRelease '-PreactNativeArchitectures=arm64-v8a,armeabi-v7a'
```

APK produit : `mobile/android/app/build/outputs/apk/release/app-release.apk`.
Le copier sur le téléphone et l'installer (autoriser les sources inconnues).

- Les adresses des services sont **inscrites dans l'APK** : si l'IP du PC Auth change, modifier
  `mobile/.env.local` puis reconstruire l'APK.
- Windows : si la construction échoue sur un chemin trop long (`ninja: error: mkdir … No such file or directory`),
  remplacer `Sdk\cmake\3.22.1\bin\ninja.exe` par une version ≥ 1.12 (l'original peut être gardé en `ninja.exe.old`).
- L'APK est signé avec la clé de développement : suffisant pour les tests, pas pour le Play Store.

### 3.4 Fichiers de configuration (non commités)

| Fichier | Variables | Modèle |
|---|---|---|
| `services/auth/.env` | `AUTH_DATABASE_URL`, `JWT_*`, `CORS_ORIGINS`, `SEED_DEMO_PASSWORD`, … | `services/auth/.env.example` |
| `web/.env.local` | `VITE_AUTH_API_URL`, `VITE_SURVEILLANCE_API_URL` | `web/.env.example` |
| `mobile/.env.local` | `EXPO_PUBLIC_AUTH_URL`, `EXPO_PUBLIC_SURVEILLANCE_URL` | `mobile/.env.example` |
| Service 2 (autre PC) | `SURVEILLANCE_DATABASE_URL`, `JWT_*`, `CORS_ORIGINS` | `SURVEILLANCE_HOST.env.example` |

Valeurs attendues :

```
# services/auth/.env  (le mot de passe PostgreSQL est fourni par l'administrateur de la base)
AUTH_DATABASE_URL=postgresql://vigie_auth:<mot-de-passe>@10.17.214.152:5432/vigie_ci_demo
CORS_ORIGINS=["http://localhost:3000","http://10.17.214.22:3000","http://localhost:8081"]
SEED_DEMO_PASSWORD=VigieDemo2026!
```

Côté service 2 : `JWT_ISSUER=vigie-ci-auth`, `JWT_AUDIENCE=vigie-ci-api`, algorithme `RS256`,
et `JWT_PUBLIC_KEY_PATH` pointant vers une **copie du fichier** `services/auth/keys/jwt_public.pem`
(copier le fichier, pas son texte : les fins de ligne doivent être identiques).
La clé privée `jwt_private.pem` ne quitte jamais le PC Auth.

---

## 4. Vérifier que tout tourne

```powershell
# PowerShell
foreach ($u in 'http://localhost:8001/health','http://10.17.214.152:8002/health') {
  try { "$u → " + (Invoke-WebRequest $u -UseBasicParsing -TimeoutSec 3).Content } catch { "$u → ARRÊTÉ ou injoignable" }
}
```

```bash
# Git Bash
curl -s http://localhost:8001/health || echo "Auth arrêté"
netstat -ano | grep ":8001" | grep LISTENING      # PID du service Auth
taskkill //PID <pid> //F                          # l'arrêter
```

Depuis le téléphone : ouvrir `http://10.17.214.22:8001/health` dans le navigateur.

| Problème | Cause probable | Solution |
|---|---|---|
| Le téléphone ne se connecte pas | Pare-feu Windows (réseau « Public ») | `New-NetFirewallRule -DisplayName "VIGIE Auth 8001" -Direction Inbound -Protocol TCP -LocalPort 8001 -Action Allow -Profile Any` (PowerShell administrateur) |
| Auth `/health` répond 503, connexion en erreur 500 | Base injoignable | Vérifier `AUTH_DATABASE_URL`, le port 5432 et `pg_hba.conf` du PC 10.17.214.152 : `host vigie_ci_demo vigie_auth 10.17.214.22/32 scram-sha-256`, puis `SELECT pg_reload_conf();` |
| Service 2 répond 401 à toutes les routes | Clé publique ou droits | Clé `jwt_public.pem` identique (comparer `Get-FileHash … -Algorithm SHA256`), droits `GRANT` ci-dessus, même base pour les deux services |
| `npm start` rend la main tout de suite | Port 8001 déjà occupé | Arrêter l'ancien processus (voir ci-dessus) |
| Envoi d'un signalement refusé (503 ou 422) | Règles d'orientation du service 2 | Voir « Limites connues » |

---

## 5. Fonctionnalités de la branche

**Service Auth** (`P-O7`, NF Sécurité) : connexion par identifiant et mot de passe, jeton JWT RS256 (60 min),
mots de passe hachés (Argon2id), limitation des tentatives, gestion des comptes, districts, localités
(avec coordonnées) et syndromes, droits vérifiés côté serveur.

**Web — superviseur** :

| Exigence | Ce qui est fait |
|---|---|
| P-O3 | Tableau de bord : signalements par localité, courbe quotidienne 30 jours, filtres syndrome / période / localité |
| P-O4 | Alertes avec leurs valeurs déclenchantes (cas récents, moyenne de référence, seuil) ; règle modifiable (fenêtre, multiplicateur, minimum) |
| P-O5 | Validation, rejet, clôture avec commentaire obligatoire ; historique des changements |
| P-O6 | Messages de prévention (titre, texte, syndrome, localités visées), brouillon / publié / archivé |
| P-B5 | Carte interactive (Leaflet + OpenStreetMap, sans clé d'API) : cercles par localité, couleur selon l'alerte, clic pour filtrer |
| P-B6 | Export CSV des signalements et impression / PDF du tableau de bord |
| — | Données en direct : rafraîchissement automatique toutes les 15 s et notification « Nouveau signalement » / « Nouvelle alerte » |

**Web — administrateur** : comptes (création, rôle, rattachement, activation), districts, localités, syndromes.

**App mobile ASC** :

| Exigence | Ce qui est fait |
|---|---|
| P-O1 | Signalement : syndrome, date d'apparition, tranche d'âge, sexe, nombre de personnes du foyer (localité de l'ASC) |
| P-O2 | Questions de gravité et niveau de vigilance fournis par le service 2 ; règles consultables (onglet Règles) |
| P-O6 | Onglet Prévention : messages de la localité, ceux liés à une alerte en tête avec « Alerte dans votre zone » |
| P-B1 | Lecture à voix haute des messages et de l'orientation |
| P-B3 | Hors connexion : signalements gardés sur le téléphone et envoyés au retour du réseau |
| — | « Ma zone » et « Prévention » se mettent à jour seules (toutes les 20 s, app au premier plan) |

---

## 6. Limites connues

- **Envoi des signalements** : il dépend des règles d'orientation publiées par le service 2.
  Tant qu'elles sont en `pending_validation`, il refuse tout envoi (503). Les règles actuelles
  « SIMULATION » (`demo_only`) exigent de cocher « je confirme que ce signalement est entièrement fictif »,
  sinon l'envoi est refusé (422). Elles ne remplissent pas encore P-O2 (signes de gravité, conduite à tenir,
  « rendez-vous au centre de santé ou appelez les secours » pour le niveau élevé).
- **Un syndrome par signalement** : le service 2 n'accepte qu'un `syndrome_id`.
- **Fond de carte** : OpenStreetMap nécessite Internet ; sans connexion, les cercles restent utilisables sur fond gris.
- **Web depuis un autre PC** (`http://10.17.214.22:3000`) : refusé par le CORS du service 2 tant que cette adresse
  n'est pas ajoutée à son `CORS_ORIGINS`. Depuis le PC Auth (`localhost:3000`), tout fonctionne.
- **IP fixes** : si l'IP d'un PC change, mettre à jour les fichiers `.env.local` (et reconstruire l'APK).
- Le parcours **citoyen** (signalement sans compte) est réalisé par une autre application.

---

## 7. Sécurité et données

- Aucun mot de passe PostgreSQL, clé privée ni clé d'API dans le dépôt : `.env`, `.env.local` et `keys/` sont ignorés par Git.
- Aucune donnée personnelle réelle : comptes, localités et signalements sont fictifs.
- Le service 2 lit la vue `identity.user_access` (id, rôle, district, localité, actif), jamais les hachages des mots de passe.
- Un ASC ne peut ni valider une alerte ni publier un message (refus 403 côté serveur).
