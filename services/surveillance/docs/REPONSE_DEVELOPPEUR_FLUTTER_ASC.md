# Réponse prête à transmettre au développeur Flutter

Bonjour,

J'ai comparé ton document au code actuel et à l'OpenAPI du Backend-2. Les routes signalements, orientation et prévention existent. Quelques adaptations du client sont nécessaires avant de remplacer les données simulées.

**1. Base Surveillance et mode courant**

Base LAN candidate : `http://10.17.214.152:8002/api/v1` ; Swagger `/docs`, OpenAPI `/openapi.json` sans `/api/v1`. Le service répond en local, mais la connectivité depuis ton téléphone reste à tester. Le processus courant est `demo_only`, version `DEMO-FICTIVE-1` : il accepte uniquement des scénarios entièrement fictifs. `VIGIE_DEMO=false` côté Flutter active le réseau, pas une validation clinique du backend.

Le mode normal est encore `pending_validation` : il renvoie 503 sans enregistrer un signalement lorsque l'orientation ne peut pas être calculée. Nous ne le passerons pas artificiellement à approved.

**2. Liste et détail**

GET `/reports` renvoie `{items,total,page,page_size,total_pages}`, pas un tableau brut. Utilise `page=1&page_size=3` pour les derniers signalements, `start_date`/`end_date` pour la période. Le tri est déjà `created_at DESC,id DESC`. `from`, `to`, `limit`, `sort` et `status` ne sont pas des filtres supportés.

L'ASC voit les signalements de **sa localité**, pas uniquement ceux qu'il a saisis. `source=asc` inclut tous les ASC de cette localité : renommer « mon activité » si nécessaire. Pour un graphique complet, récupérer toutes les pages et grouper en UTC. Le détail renvoie un objet seul ; absent ou hors périmètre donne 404, volontairement.

**3. Champs à aligner**

- Pas de `status` de traitement sur un signalement : ni transmis/en_attente/traite. Retirer les compteurs de traitement ou les indiquer indisponibles.
- Âges : `0-4`, `5-14`, `15-24`, `25-44`, `45-64`, `65+`.
- Sex : `male`, `female`, `unspecified`, pas `unknown`.
- Tous les identifiants sont des UUID fournis par les référentiels ; pas de slugs tels que report-123.
- Vigilance individuelle : `low`, `moderate`, `high`. Aucun indice 0–100, ni par personne ni par localité ; ne pas en fabriquer.
- POST `/reports` renvoie également `source` et `created_at`. Le corps de création reste celui convenu, sans champs calculés.

**4. Orientation**

GET `/orientation/rules` renvoie aussi `source_urls`. Les questions ont des `syndrome_codes` explicites non vides : filtrer sur le code sélectionné. Envoyer exactement toutes leurs clés, avec des booléens. Lire les trois questions fictives du mode courant plutôt que coder des signes médicaux en dur. Afficher les consignes reçues et « Cet outil ne pose pas de diagnostic. », ainsi que l'indication de simulation.

**5. Carte, cloche et prévention**

Aucune route `/public/map/localities` ni `/map/localities` n'est implémentée : gérer 404/masquer la carte sanitaire pour cette intégration. GET `/alerts` existe mais est réservé aux superviseurs ; ASC → 403. Conserver la cloche sur GET `/prevention/messages?locality_id=<UUID>` : sa pagination correspond à ton format. `is_priority=true` exige une alerte liée actuellement validée et la même localité ; `alert_id:null` implique ici `is_priority:false`.

**6. Auth et référentiels**

Login, me, syndromes, localities et districts restent chez Backend-1/port 8001, sans duplication dans Backend-2. Son adresse réelle, son compte ASC fictif et son mot de passe doivent être fournis par son responsable ; Auth n'était pas accessible sur mon localhost:8001 lors de l'audit. Je ne peux pas confirmer son format déployé de full_name ni un matricule. Les quatre codes partagés sont fever_rash, fever_cough, acute_diarrhea, fever_only ; désactiver « other », qui n'est pas supporté par l'orientation actuelle.

**7. Erreurs et web**

Backend-2 renvoie `{"error":{"code":"FORBIDDEN","message":"Permissions insuffisantes.","details":[]}}`, pas `{"detail":...}`. 401 invalide la session professionnelle ; 403/404/422/503 doivent être traités séparément. Un token invalide sur POST reports est bien refusé.

Les origines web actuellement autorisées sont `http://localhost:3000`, `http://127.0.0.1:3000`, `http://10.17.214.22:3000`. Si ton build utilise une autre origine/port, il faut la configurer explicitement sur les deux services. Les appels natifs ne dépendent pas de CORS. Ne pas utiliser localhost depuis le téléphone pour joindre le PC.

**8. Données finales et suite**

On conserve le jeu P-O8 : au moins 300 signalements fictifs sur 45 jours et 8 localités, avec un foyer ; le générateur actuel prévoit 400. Dix signalements/30 jours et cinq localités ne suffisent pas. Sans auteurs ASC explicitement préparés, les données seed peuvent être citoyennes et ton filtre source=asc sera vide.

Aucun nouveau endpoint, score, workflow ou migration Backend-2 n'est nécessaire pour ce MVP ; les principales corrections sont dans le mapping client et, si besoin, la configuration réseau/CORS. Les 238 tests unitaires ont été relancés avec succès pendant l'audit. La précédente suite complète Mission 08 comptait 367 tests réussis ; aucune nouvelle recette avec ton application Flutter réelle n'est encore déclarée réussie.

Les deux documents joints donnent la matrice complète, les JSON, commandes PowerShell et le parcours de recette. Dès que Backend-1 confirme son URL et le compte fictif, on peut vérifier ensemble connexion → création fictive → liste/détail → prévention, en conservant l'interface superviseur et les permissions existantes.
