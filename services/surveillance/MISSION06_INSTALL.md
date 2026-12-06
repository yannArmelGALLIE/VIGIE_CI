# Installation locale — Mission 06 (patch de la Mission 05)

Ce ZIP contient seulement 8 fichiers, à copier dans services/surveillance, en conservant leur arborescence. Ne pas extraire dans la racine du dépôt. Les fichiers app/main.py et tests/unit/test_app.py sont les seules versions remplacées. Si vous les avez modifiés après Mission05, sauvegardez-les et fusionnez seulement les deux imports / include_router et les nouvelles entrées d'inventaire. Aucun fichier .env, clé, migration, kit dev_local ou donnée n'est fourni ni modifié.

1. Arrêter le serveur (Ctrl+C). Depuis services/surveillance, exécuter git status --short. Conserver une sauvegarde de app/main.py et tests/unit/test_app.py hors du dépôt avant extraction.
2. Extraire le ZIP dans services/surveillance.
3. Exécuter `.\.venv\Scripts\python.exe -m pytest tests/unit -q` puis `.\.venv\Scripts\python.exe -m scripts.test_postgresql --pg-bin 'C:\Program Files\PostgreSQL\18\bin'`. Le lanceur existant crée ses bases temporaires, pas vigie_ci_dev. Ne pas lancer de tests destructifs sur vigie_ci ou vigie_ci_dev.
4. Redémarrer avec `.\.venv\Scripts\python.exe -m dev_local.dev start --auto`.
5. Générer un token local dans un autre terminal avec `.\.venv\Scripts\python.exe -m dev_local.dev token test_supervisor`, puis Authorize dans Swagger.
6. Tester GET /api/v1/dashboard/summary et timeseries. Sur vigie_ci_dev, les données des 30 derniers jours et le périmètre du superviseur déterminent les chiffres ; ne pas attendre obligatoirement 400. Tester le filtre Bouaké pour retrouver l'alerte existante.
7. Pour la prévention, valider l'alerte fictive via PATCH /alerts/{id}/status. Créer un brouillon de test avec le même syndrome/localité et l'UUID de l'alerte, puis publier via PATCH /management/messages/{id}. Vérifier GET /prevention/messages?locality_id=... sans token : message prioritaire. Tester une autre localité ; le message ne doit pas apparaître. Si vous clôturez l'alerte, la priorité disparaît mais le message reste publié ; cette transition est définitive pour l'épisode. Ne clôturez pas votre alerte destinée à la démonstration si vous souhaitez la conserver validée.

Validation effectuée ici : imports des routers, compilation Python et 7 tests unitaires ciblés réussis. PostgreSQL et les dépendances exactes du projet ne sont pas installés ici : la suite complète et les 5 nouveaux cas PostgreSQL n'ont pas été exécutés. Pas de déclaration de réussite de l'intégration avant les résultats locaux.

Journal IA proposé : Mission06 — ChatGPT — implémentation des 4 GET dashboard et 4 opérations prévention selon API_CONTRACT v1 ; 7 tests unitaires ciblés réussis ; tests PostgreSQL fournis, en attente d'exécution locale ; aucune migration, donnée ou secret modifié. Règles cliniques et intégration Auth réelle toujours en attente.
