# VIGIE CI — simulation technique d'orientation (non clinique)

Ce kit ne valide aucune règle sanitaire et ne modifie pas `config/orientation.json` ni le démarrage normal. Il ne satisfait pas à lui seul P-O2. Les scénarios faible/modéré/élevé sont sélectionnés explicitement par trois booléens fictifs, et ne correspondent à aucun symptôme ni jugement clinique. Ne jamais saisir de données réelles. Afficher un bandeau « SIMULATION — DONNÉES FICTIVES — AUCUN CONSEIL MÉDICAL » sur tous les écrans concernés, y compris les badges de vigilance. Ne pas présenter ce mode comme un protocole validé.

## Installation

Extraire le ZIP dans `services/surveillance/`. Les deux fichiers Python sont nouveaux. Aucune migration, aucune dépendance supplémentaire, aucun remplacement de fichier existant. Arrêter le serveur avant de relancer.

```powershell
.\.venv\Scripts\python.exe -m pytest tests/unit/test_orientation_demo.py -q
.\.venv\Scripts\python.exe -m scripts.run_orientation_demo --local-fixtures --confirm-fictitious-data --auto
```

Le serveur utilise `vigie_ci_dev` et les JWT fictifs du kit local. Il écoute par défaut sur 127.0.0.1:8002. Le démarrage vérifie les fixtures, migrations, utilisateur et nom de base. Pour un test LAN explicitement fictif avec l'équipe, ajouter `--lan` après avoir restreint le pare-feu aux coéquipiers et configuré les origines CORS. Le serveur n'est pas destiné à Internet. Le frontend doit afficher le bandeau avant tout test. Les JWT fictifs restent locaux à ce mode, et la clé privée n'est jamais transmise.

Dans un deuxième PowerShell :

```powershell
.\.venv\Scripts\python.exe -m dev_local.dev token test_asc
```

Swagger : http://127.0.0.1:8002/docs. `GET /api/v1/orientation/rules` renvoie `version=DEMO-FICTIVE-1`, `X-Orientation-Status: demo_only`, trois questions et les trois niveaux fictifs. Le champ `source_urls` est vide car ces scénarios ne sont pas médicaux. Dans `POST /api/v1/reports`, utiliser les UUID de la localité de l'ASC et d'un syndrome actif, une date non future et les autres champs habituels. Exemple de `severity_answers` :

```json
{"demo_fictif": true, "demo_niveau_eleve": false, "demo_niveau_modere": true}
```

Résultat attendu : HTTP 201, `vigilance_level=moderate`, message d'orientation indiquant explicitement la simulation. Si les deux sélecteurs sont vrais, le scénario élevé est choisi. Si la confirmation fictive est fausse/absente, HTTP 422 et aucune insertion. Aucun changement dans les contrôles JWT, RBAC, référentiels ou transactions. Les signalements créés sont enregistrés dans la base fictive et ne doivent pas être transférés en production.

## Avec le vrai service Auth

Pour tester la connexion Auth réelle ET la simulation, préparer une base distincte `vigie_ci_demo` avec les véritables migrations des deux services et uniquement des comptes/référentiels/données de démonstration. Cette base n'est pas créée par le script. Les deux services doivent la cibler et Surveillance doit disposer de la clé publique Auth correspondante. Configurer la destination et la clé publique dans l'environnement de la session (sans exposer les secrets). Avec APP_ENV=development, lancer :

```powershell
.\.venv\Scripts\python.exe -m scripts.run_orientation_demo --confirm-fictitious-data --auto --lan
```

Sans `--local-fixtures`, seules la base `vigie_ci_demo` sur localhost et l'identité PostgreSQL `vigie_surveillance` sont autorisées. La base principale `vigie_ci` est refusée. L'option `--lan` n'est nécessaire que pour l'accès depuis un autre PC. Restreindre l'accès réseau et conserver la mention simulation sur le frontend. Les tests avec un véritable JWT ne sont possibles qu'après les migrations et permissions Auth.

## Retour au mode normal

Arrêter avec Ctrl+C et relancer la commande normale `python -m scripts.run` (ou le kit dev habituel pour vigie_ci_dev). Le fichier d'orientation initial reste intact et bloque toujours les signalements si les règles approuvées manquent. Si une version clinique est fournie, appliquer la procédure `docs/ORIENTATION_VALIDATION.md` et documenter sa validation humaine. Ne jamais modifier artificiellement `approval_reference` ou `status=approved`.

## Vérifications

12 tests unitaires ciblés réussis avec les sources des Missions 05/06 : trois niveaux fictifs sur les quatre syndromes, confirmation, contrat public, absence de fausse approbation, garde de base et conservation du comportement normal. Les tests PostgreSQL, le démarrage réel, les JWT Auth et l'intégration frontend restent à exécuter sur votre PC. Relancer la suite complète après installation ; si le périmètre est identique aux 295 tests précédents, 307 tests sont attendus.
