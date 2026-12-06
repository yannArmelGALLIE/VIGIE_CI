# Render / Neon — diagnostic sécurisé du démarrage

6 décembre 2026. Aucun mot de passe, URL complète, clé ou jeton dans ce document. Aucune donnée Neon modifiée ; aucune migration ou attribution de droits exécutée.

## Conclusion et degré de certitude

Le message initial `OperationalError` ne suffit pas à identifier la cause sur Render : il masquait à la fois l'étape et l'erreur du pilote. Les variables et la version libpq réellement chargées dans le conteneur Render ne sont pas accessibles depuis ce poste. **La cause exacte de l'échec Render reste à confirmer par le nouveau diagnostic dans ce conteneur.**

Constats reproduits avec la configuration Neon locale actuelle :

- `sslmode=verify-full`, certificat CA relatif `certs/neon-ca.pem`, rôle/destination conformes au garde-fou cloud ; timeout effectif 3 s.
- Depuis un autre répertoire : échec à `engine.connect()`, certificat racine introuvable, avant toute requête SQL. Le certificat existe bien sous le dossier du microservice. C'est une dépendance au répertoire courant, corrigée dans `build_engine` en résolvant les chemins de CA relatifs par rapport au service.
- Depuis le dossier du microservice : connexion réussie, TLS client actif, rôle/base attendus, migration `0002_surveillance_data`, et contrôle de démarrage d'origine réussi.
- Le fichier CA local n'apparaît pas dans l'index Git et `*.pem` est ignoré. **Si Render utilise ce même chemin sans fournir le certificat séparément, son absence peut expliquer l'échec.** Aucun certificat n'a été ajouté au dépôt.
- Variante explicite `sslrootcert=system`, même endpoint et mêmes identifiants : échec de vérification du certificat avec la confiance OpenSSL par défaut de Windows ; succès en définissant, uniquement pour cet essai, `SSL_CERT_FILE` vers le bundle installé de `certifi`. Ce résultat ne prouve pas que le magasin Linux de Render est défectueux.
- Après installation du correctif de chemin CA, un nouvel essai a échoué explicitement à `db_connect` avec `CONNECTION_TIMEOUT` et `connect_timeout_seconds=3`, alors que le fichier CA était présent. Un nouvel essai avec `DB_CONNECT_TIMEOUT=15` a franchi connexion, migration et contrôles Identity avec TLS client vérifié. Le compute peut avoir évolué entre essais : cela justifie une marge de connexion, sans prouver un démarrage à froid ni la cause unique sur Render.
- Pas d'échec d'authentification, DNS, quota ou saturation observé dans les connexions réussies. Cela n'exclut pas un incident antérieur ou spécifique à Render.

Le refus `42501` observé pour SELECT sur `identity.districts` est distinct : cette table existe mais le rôle n'a pas ce droit. Elle ne fait pas partie des quatre lectures du contrôle initial ; ce refus n'explique pas l'OperationalError rapportée. Aucun GRANT automatique : coordonner le besoin de lecture contractuel avec Backend-1 si nécessaire. Ne pas accorder la lecture des hashes d'`identity.users`.

## Délais réellement utilisés

`app/core/config.py` : `DB_CONNECT_TIMEOUT=3` par défaut, plage 2–30 s ; `DB_POOL_TIMEOUT=3`, plage 1–30 s ; `DB_STATEMENT_TIMEOUT_MS=3000`, plage 100–30000 ms.

`build_engine` passe explicitement `connect_args['connect_timeout']=settings.db_connect_timeout`. Ce paramètre **remplace** celui de l'URL lors de l'appel au pilote ; un `connect_timeout=15` dans l'URL ne corrige donc pas un `DB_CONNECT_TIMEOUT` resté à 3. Un test intercepte les paramètres réellement transmis avant le réseau et vérifie cette priorité.

Le délai de pool concerne l'attente d'une connexion disponible ; le statement_timeout concerne les requêtes ; aucun des deux n'est le délai TCP/TLS. Le connect_timeout n'est pas une échéance globale de tout le script : résolution DNS, initialisation SQL et tentatives/adresses peuvent contribuer au temps total.

Pour Render, définir `DB_CONNECT_TIMEOUT=15` est la correction de configuration minimale recommandée face au timeout de 3 s effectivement reproduit. Le contrôle initial a réussi avec cette valeur lors du nouvel essai local. **Ce n'est pas une correction d'un certificat absent, d'un mot de passe invalide ou d'un quota dépassé.** Les valeurs par défaut et le fichier .env n'ont pas été changés.

## Psycopg, libpq et TLS

Environnement local vérifié : `psycopg==3.3.9`, implémentation `binary`, libpq chargée et de compilation `180004` (18.4), `pip check` sans dépendance cassée. Aucune réinstallation.

`sslrootcert=system` est pris en charge à partir de libpq 16. La libpq 18.4 locale convient. Avec l'implémentation binary, la bibliothèque embarquée compte : la présence de PostgreSQL 18 installé sur le système ne suffit pas à prouver la version utilisée par Render. Le nouveau diagnostic affiche `libpq_runtime` et `psycopg_impl` dans le conteneur.

`system` signifie les racines de confiance de l'implémentation TLS. Le bundle utilisé par OpenSSL peut dépendre de `SSL_CERT_FILE`/`SSL_CERT_DIR` ; cela ne garantit pas automatiquement l'utilisation du magasin Windows. Le code ne remplace jamais `verify-full` par `require`, ne désactive jamais la vérification et n'effectue aucun repli silencieux sur une autre autorité de confiance.

Sur Neon, vérifier TLS avec `connection.driver_connection.pgconn.ssl_in_use` : `pg_stat_ssl` côté PostgreSQL peut décrire la liaison interne proxy→compute et renvoyer false alors que client→proxy est chiffré et vérifié. Les essais rapportés ont confirmé **client_tls=true**.

## Commandes Render proposées

Après disponibilité du code corrigé dans Render, exécuter d'abord cette commande dans son Shell, avec les variables existantes (aucune URL à copier dans les logs) :

```sh
python -m scripts.run_orientation_demo --cloud-demo --confirm-fictitious-data --diagnose-db
```

Ce mode ne lance ni Uvicorn, ni détection, ni génération de clés, ni migration. Même si `--auto` est ajouté, la détection reste désactivée. `--local-fixtures` est refusé dans ce mode pour éviter la génération de clés du kit local. Les lectures sont dans des transactions READ ONLY ; les inventaires ne lisent aucune ligne métier et ne font aucun GRANT.

Si le diagnostic confirme un problème de confiance système, une configuration portable conservant TLS vérifié est :

1. Dans la variable secrète existante `SURVEILLANCE_DATABASE_URL`, conserver hôte/base/rôle/mot de passe et `sslmode=verify-full` ; utiliser uniquement le paramètre public `sslrootcert=system`. Ne pas publier cette variable complète.
2. Faire pointer `SSL_CERT_FILE` vers le bundle installé de `certifi`. Les valeurs des variables du tableau Render ne sont pas des commandes shell : ne pas y coller littéralement `$(...)`.
3. Résoudre le chemin au démarrage, sans réinstaller de dépendance :

```sh
SSL_CERT_FILE="$(python -c 'import certifi; print(certifi.where())')" DB_CONNECT_TIMEOUT=15 SURVEILLANCE_PORT="$PORT" python -m scripts.run_orientation_demo --cloud-demo --confirm-fictitious-data --auto --lan
```

Cette commande conserve tous les garde-fous existants. Elle suppose `sslrootcert=system` ; `SSL_CERT_FILE` ne remplace pas un fichier explicite manquant dans `sslrootcert`. Vérifier d'abord la même configuration avec `--diagnose-db` à la place de `--auto --lan`. `APP_ENV=development` reste requis par le mode simulation ; ne pas changer son contrôle pour autoriser production. Ne pas basculer vers le propriétaire Neon ou un hôte pooler non autorisé.

Alternative si un fichier CA approuvé est fourni au conteneur : utiliser son chemin existant (relatif au service après le correctif, ou absolu) et garder `verify-full`. Sa présence locale ne prouve pas sa présence dans l'image. Ne pas committer des clés privées avec un bundle public.

## Étapes et catégories de diagnostic

Les logs JSON n'impriment jamais l'exception brute, la chaîne de connexion, les paramètres SQL, Settings ou les valeurs soumises. Ils contiennent des catégories sur liste blanche, SQLSTATE, étapes fixes et paramètres non secrets.

Exemple de forme, **pas une erreur constatée sur Render** :

```json
{"event":"startup_failed","stage":"db_connect","category":"TLS_CERTIFICATE_UNAVAILABLE","sqlstate":null,"connection_invalidated":false}
```

Étapes : configuration → simulation_guard → app_configuration → db_connect → db_read_only → db_destination_and_role → db_migration → db_dependency_* → db_client_tls → demo_configuration → uvicorn_start. En diagnostic seulement : inventaire des permissions puis sortie. L'erreur indique la dernière étape commencée.

| Catégorie | Sens et contrôle suivant |
|---|---|
| PG_AUTHENTICATION_FAILED | Authentification PostgreSQL/SQLSTATE 28P01 ou 28000 ; vérifier le secret et le rôle dans Render, sans les afficher |
| TLS_CERTIFICATE_UNAVAILABLE | CA/certificat impossible à lire ; vérifier le fichier dans le conteneur et la version libpq si `system` |
| TLS_CERTIFICATE_INVALID | Chaîne, validité ou nom du certificat ; vérifier le magasin et le hostname, jamais désactiver TLS |
| CONNECTION_TIMEOUT | Délai de connexion reconnu ; vérifier DB_CONNECT_TIMEOUT et état du compute/réseau |
| DNS_RESOLUTION_FAILED | Résolution du nom impossible ; vérifier DNS et le hostname configuré |
| NEON_ENDPOINT_UNAVAILABLE | Signal explicite d'indisponibilité/initialisation ; vérifier le compute et l'état Neon |
| NEON_QUOTA_EXCEEDED | Signal explicite de quota ; vérifier les limites du projet dans Neon |
| PG_TOO_MANY_CONNECTIONS | 53300 ou saturation explicite ; vérifier connexions et nombre de workers |
| PG_PERMISSION_DENIED | 42501 ; l'étape identifie l'objet testé, coordonner les droits minimaux |
| POOL_WAIT_TIMEOUT | Attente du pool local, distincte d'une connexion réseau |
| QUERY_TIMEOUT / QUERY_CANCELLED | Requête annulée ; ne pas l'assimiler à un problème TLS |
| CONNECTION_INTERRUPTED | Connexion existante perdue ; transaction à reprendre au niveau approprié, pas de replay aveugle |
| DATABASE_DEPENDENCY_MISSING | Table/schéma absent ; vérifier migrations et Identity, sans les créer automatiquement |
| NETWORK_UNREACHABLE | Refus/réseau inaccessible ; ne prouve pas une panne Neon |
| PG_RESOURCE_LIMIT | Limite PostgreSQL générique, pas nécessairement un quota Neon |
| DATABASE_FAILURE_UNCLASSIFIED | Message non reconnu ; aucune cause inventée ni message brut publié |

Les SQLSTATE sont prioritaires lorsque disponibles. Les erreurs de connexion ont souvent SQLSTATE null : les signatures textuelles donnent une catégorie utile, pas une preuve universelle. Partager seulement les événements `database_runtime`, `startup_stage` et `startup_failed` pour confirmer la cause Render.

## Base et permissions constatées en lecture seule

Migration active : `surveillance.alembic_version_surveillance = 0002_surveillance_data`. Présence d'Identity : users, districts, localities, syndromes, user_access. Lectures LIMIT 0 réussies sur user_access/localities/syndromes et les sept tables Surveillance ; lecture refusée sur districts (42501). Aucune lecture de hashes/users effectuée. Métadonnées de droits INSERT/UPDATE présentes sur les sept tables Surveillance ; les contraintes et triggers restent applicables. Aucun privilège modifié.

L'inventaire additionnel ne modifie pas les garde-fous de démarrage ni les permissions pour rendre le test artificiellement vert. Un succès du mode diagnostic confirme les contrôles initiaux ; les droits supplémentaires affichés doivent être examinés selon les usages. Il ne prouve ni l'état de la facturation Neon, ni la présence de données de démo, ni une recette métier complète.

## Pool et connexions interrompues

`pool_pre_ping=True` est déjà activé. Pool SQLAlchemy par défaut : jusqu'à 5 connexions persistantes et 10 supplémentaires par moteur/processus ; `DB_POOL_TIMEOUT` ne change pas cette capacité. Multiplier les workers multiplie les pools. Aucune augmentation du pool ni changement d'endpoint dans ce correctif.

Essai réel : une connexion de diagnostic propre, rendue au pool, a été fermée côté client ; le checkout suivant l'a remplacée et SELECT 1 a réussi avec TLS. Aucune session tierce n'a été interrompue. Pre-ping aide au checkout, mais ne répare pas une transaction perdue au milieu d'une requête. Les services existants gèrent les SQLAlchemyError/rollback et le rattrapage de détection ; aucun POST n'est automatiquement rejoué, pour éviter les doublons.

## Tests et fichiers

54 tests ciblés réussis ; suite unitaire complète **271 réussis**, 0 échec, deux avertissements préexistants. Tests de classification/auth/TLS/DNS/quotas/permissions, absence de secrets dans les logs, timeout réellement transmis, chemins CA, diagnostic sans serveur/détection et maintien des restrictions cloud. `pip check` : aucune dépendance cassée. Les essais Neon ont utilisé seulement métadonnées/SELECT et transactions READ ONLY. Aucune migration ou test d'écriture sur Neon.

Fichiers concernés : `app/core/database.py`, nouveau `app/core/database_diagnostics.py`, `scripts/run_orientation_demo.py`, nouveau `tests/unit/test_database_diagnostics.py`, ce document et section README. `app/core/config.py` et les dépendances ont été inspectés mais ne nécessitent pas de modification. Aucun changement d'.env, certificats, clés, code d'orientation ou contrat API. Aucun commit/push.

```powershell
.\.venv\Scripts\python.exe -m pytest tests/unit -q
.\.venv\Scripts\python.exe -m scripts.run_orientation_demo --cloud-demo --confirm-fictitious-data --diagnose-db
```

Références officielles consultées : [PostgreSQL 16, sslrootcert/system et délais](https://www.postgresql.org/docs/16/libpq-connect.html), [Psycopg, implémentations et libpq chargée](https://www.psycopg.org/psycopg3/docs/api/pq.html), [Neon, erreurs de connexion](https://neon.com/docs/connect/connection-errors), [SQLAlchemy, pre-ping et limites sur les déconnexions](https://docs.sqlalchemy.org/en/20/core/pooling.html).
