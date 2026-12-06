# Démonstration reproductible — décision de l'équipe de suivi requise

Le gel annoncé est le 6 décembre 2026 à 07h30, la finale le 12 décembre. Cette note prépare les options ; elle ne prétend pas autoriser une modification des données après le gel.

## Option à faire approuver avant le gel

Préparer une base exclusivement fictive dont le nom finit par `_demo`, ses référentiels Auth et le dataset Mission 04 avec date de référence fixe `2026-12-05`. Configurer la même référence pour le moteur de démonstration. Conserver code, données et configuration approuvés ; annoncer la simulation à l'oral et visuellement. Ne jamais utiliser ce mode sur des données sanitaires réelles.

Le comportement normal reste UTC réel. La date fixe nécessite simultanément `DETECTION_DEMO_AS_OF`, `DETECTION_DEMO_ACKNOWLEDGED=true`, une base `_demo` ou `_test` et APP_ENV différent de production. Le serveur refuse autrement de démarrer. Aucun paramètre HTTP ne permet au client de choisir une autre horloge.

Commandes PowerShell depuis `services/surveillance/`, uniquement après autorisation de la base de démonstration et installation des dépendances Identity :

```powershell
# La connexion doit déjà viser la base fictive approuvée ; ne pas afficher .env.
.\.venv\Scripts\python.exe -m alembic current
.\.venv\Scripts\python.exe -m alembic upgrade head
.\.venv\Scripts\python.exe -m scripts.seed_reports --dry-run --as-of 2026-12-05 --seed 42 --count 400
.\.venv\Scripts\python.exe -m scripts.seed_reports --apply --as-of 2026-12-05 --seed 42 --count 400
$env:APP_ENV='development'
$env:DETECTION_DEMO_AS_OF='2026-12-05'
$env:DETECTION_DEMO_ACKNOWLEDGED='true'
$env:DETECTION_AUTO_ENABLED='true'
.\.venv\Scripts\python.exe -m scripts.run
```

Ajouter les UUID réels de démonstration au seed via `--demo-asc-id` et `--outbreak-locality-id` si nécessaire ; ne pas copier les UUID des fixtures de tests dans la base principale. Auth doit émettre le JWT du superviseur de la zone ; Swagger permet de s'authentifier sans enregistrer le token dans ce document.

Scénario : le démarrage évalue les données, GET `/alerts` affiche l'alerte du foyer, GET `/alerts/{id}` expose 18 récents / 16 historiques / moyenne 4 / seuil 8 / ratio 4,5 ; POST `/alerts/evaluate` ne duplique rien ; PATCH permet validation puis clôture ; historique visible. PUT `/alert-settings` montre l'effet de paramètres sur l'état courant sans modifier la justification de l'alerte passée. Une alerte rejetée ou clôturée ne réapparaît pas tant que le moteur n'a pas observé un retour sous seuil puis une nouvelle hausse.

## Attention aux répétitions de la démonstration

Les décisions sont persistantes, l'historique est append-only. Ne pas effacer des alertes ou leur état pour simuler un nouveau succès. Préparer avant le gel un état initial/copie de démonstration et faire approuver par l'équipe de suivi les éventuelles restaurations, répétitions et changements de paramètres autorisés. Ne pas supposer qu'un reseed ou une restauration après le gel est permis.

Si une horloge fixe n'est pas autorisée, montrer le fonctionnement à date réelle : au 12 décembre, le dataset qui s'arrête au 4 décembre ne contient aucun signalement dans J-7..J-1 (5..11 décembre). Le moteur ne crée donc pas une nouvelle alerte pour ce foyer. Une alerte historique du 5 reste consultable avec ses fenêtres d'origine ; elle ne décrit pas la situation du 12. Autre option à faire valider : démonstration par preuves de tests enregistrées avant gel, explicitement présentées comme telles.

Le moteur ne dépend pas des règles médicales encore en attente. Le parcours citoyen complet, lui, reste conditionné à leur approbation. Aucune règle médicale n'est activée pour la démonstration statistique.
