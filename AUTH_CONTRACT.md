# VIGIE CI — Contrat d'authentification et d'autorisation

**Version 1.0 — proposition à valider — 5 décembre 2026**

Références : cahier des charges ADUTI 2026, sections 2.3 à 2.6 et 3.3 à 3.6. Le rôle citoyen est anonyme ; l'authentification concerne les professionnels. Les conventions ci-dessous sont proposées pour le sprint.

## 1. Stack, responsabilités et flux

Python 3.12, FastAPI, PyJWT[crypto], pwdlib[argon2], PostgreSQL, SQLAlchemy 2, Psycopg 3, Pydantic 2. Auth Service (port 8001) possède les comptes, référentiels, émet les JWT ; Surveillance Service (8002) vérifie les JWT et applique les autorisations métier. Le frontend transmet le token à chaque requête protégée.

1. Le frontend envoie `POST /api/v1/auth/login` au service Auth.
2. Auth vérifie les identifiants et l'activité du compte, renvoie un JWT signé.
3. Frontend envoie `Authorization: Bearer <access_token>` au service concerné.
4. Chaque service vérifie signature, claims, compte actif et périmètre courant ; le service Surveillance lit `identity.user_access` et les référentiels, sans lire les hashes des mots de passe.
5. L'API renvoie les données autorisées ou une erreur standardisée.

## 2. Connexion

`POST /api/v1/auth/login`, Content-Type `application/json` :

```json
{"username":"supervisor_demo","password":"<mot-de-passe-de-demo>"}
```

200 OK :

```json
{
  "access_token": "eyJ...",
  "token_type": "bearer",
  "expires_in": 3600,
  "user": {
    "id": "11111111-1111-4111-8111-111111111111",
    "username": "supervisor_demo",
    "role": "supervisor",
    "district_id": "22222222-2222-4222-8222-222222222222",
    "locality_id": null
  }
}
```

Identifiants illustratifs. Échec de connexion : 401 générique (ne pas révéler si le compte existe). `GET /api/v1/auth/me` renvoie l'objet `user` actuel. Mot de passe haché Argon2id, jamais renvoyé ou journalisé. Limiter les tentatives de connexion ; utiliser HTTPS si hébergé. Le MVP n'impose pas de refresh token : reconnexion à expiration, déconnexion = suppression du token côté frontend (pas de révocation individuelle immédiate sauf changement de compte/droits). Ne pas conserver les tokens en clair dans les logs ; stockage en mémoire côté client conseillé pour le prototype.

## 3. JWT — format commun

Algorithme fixé : RS256. Auth signe avec clé privée ; Surveillance reçoit uniquement la clé publique. Émetteur `vigie-ci-auth`, audience `vigie-ci-api`, durée 3600 secondes, horloge UTC. Exemple de payload (timestamps illustratifs) :

```json
{
  "sub": "11111111-1111-4111-8111-111111111111",
  "username": "supervisor_demo",
  "role": "supervisor",
  "district_id": "22222222-2222-4222-8222-222222222222",
  "locality_id": null,
  "iss": "vigie-ci-auth",
  "aud": "vigie-ci-api",
  "iat": 1796464800,
  "exp": 1796468400
}
```

Vérifier explicitement RS256, signature, `iss`, `aud`, `exp`, `iat`, présence de tous les champs ci-dessus, UUID valides pour `sub` et les rattachements non nuls, cohérence des rôles/rattachements. Une tolérance d'horloge courte (30 s maximum, proposée) est possible. Refuser les tokens altérés, expirés, incomplets ou dont les droits diffèrent de `identity.user_access`. Le token n'est pas chiffré : aucune donnée médicale ou secrète dans les claims. Utiliser HTTPBearer dans FastAPI pour le login JSON.

## 4. Matrice RBAC

| Action | Anonyme | ASC | Superviseur | Admin |
|---|:---:|:---:|:---:|:---:|
| Créer un signalement + orientation | oui | oui | non | non |
| Lire référentiels actifs et règles | oui | oui | oui | oui |
| Lire messages publiés | oui | oui | oui | oui |
| Lire signalements de sa localité | non | oui | oui (district) | non |
| Dashboard, alertes, historique | non | non | oui (district) | non |
| Modifier paramètres / évaluer | non | non | oui (district) | non |
| Valider / rejeter / clôturer alerte | non | non | oui (district) | non |
| Gérer messages de prévention | non | non | oui (district) | non |
| Gérer comptes / districts / localités / syndromes | non | non | non | oui |

- ASC : `district_id` et `locality_id` requis. Création et lecture limitées à sa localité. `source=asc`, `reported_by=sub` calculés serveur.
- Superviseur : district requis ; lecture et écriture métier seulement dans son district, même pour les accès directs par UUID. Les filtres facultatifs ne peuvent pas élargir ce périmètre. Vérifier les localités de chaque message.
- Admin : gestion technique, pas d'héritage automatique des droits sanitaires.
- Citoyen : accès sans token sur les routes publiques ; pas de compte ni d'identifiant personnel. Création `source=citizen`, `reported_by=null`. Si un token est présenté sur POST reports, il doit être valide et de rôle ASC ; ne jamais transformer un token invalide en accès anonyme.

## 5. Erreurs et contrôles

401 : token absent sur route protégée, invalide, expiré, compte désactivé ou claims obsolètes (en-tête `WWW-Authenticate: Bearer`). 403 : rôle non autorisé ou filtre explicitement hors périmètre. 404 : ressource par UUID inexistante ou hors périmètre. 422 : entrée invalide. Format JSON commun, voir API_CONTRACT.md.

Contrôles à tester : anonyme peut signaler ; ASC ne peut pas publier/valider ; ASC ne peut pas lire/écrire hors localité ; superviseur ne peut pas agir hors district ; admin ne peut pas valider ; token expiré/refusé ; compte désactivé/refusé ; mot de passe absent des réponses ; token corrompu sur route publique de signalement refusé.

## 6. Configuration et secrets

Variables communes : `JWT_ALGORITHM=RS256`, `JWT_ISSUER=vigie-ci-auth`, `JWT_AUDIENCE=vigie-ci-api`, `ACCESS_TOKEN_EXPIRE_MINUTES=60`, `JWT_PUBLIC_KEY_PATH`. Auth seul : `JWT_PRIVATE_KEY_PATH`, `AUTH_DATABASE_URL`. Surveillance seul : `SURVEILLANCE_DATABASE_URL`. Les URLs PostgreSQL sont au format `postgresql+psycopg://...`. Chaque service charge ses propres variables ; ne pas partager les secrets Auth avec Surveillance. Exclure `.env`, `keys/`, `*.pem` du dépôt et de l'archive de source ; documenter comment générer des clés de démo localement. `.env.example` contient uniquement des placeholders. CORS : autoriser explicitement l'origine frontend (par défaut `http://localhost:3000`) et l'en-tête Authorization, pas toutes les origines avec credentials.

## 7. Points à valider

RS256, expiration de 60 minutes, login JSON, permissions par district/localité et mécanisme de vérification des comptes sont proposés. Les comptes fictifs de démo et leurs mots de passe sont à coordonner dans le README, sans utiliser de véritables secrets ou données personnelles.
