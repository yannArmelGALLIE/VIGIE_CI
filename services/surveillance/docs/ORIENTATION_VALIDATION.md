# Orientation : dossier à faire valider humainement

**Complément Mission 08 :** voir [le dossier de propositions](ORIENTATION_RULES_PROPOSAL.md) pour les sources communautaires, pédiatriques, IITT et nationales, les questions/matrice, les limites frontend et la proposition de traçabilité. Le candidat séparé reste non activé ; ce document conserve l'historique des premières recherches.

Statut au 5 décembre 2026 : **aucune règle clinique approuvée**. P-O2 est préparé techniquement mais non validé. La configuration livrée ne contient ni question active, ni règle, ni consigne basse/modérée. `POST /api/v1/reports` renvoie 503 sans insertion tant que le moteur ne peut classer la combinaison reçue. Ne pas remplacer cette indisponibilité par « low ».

## Sources consultées et proposition de travail

Les sources institutionnelles suivantes ont été vérifiées le 5 décembre 2026. Ce sont des références documentaires, pas un protocole directement transposable aux quatre syndromes du projet.

- [OMS — Choléra](https://www.who.int/news-room/fact-sheets/detail/cholera) : une diarrhée aqueuse aiguë peut entraîner rapidement une déshydratation sévère. Proposition à examiner avec le référent sanitaire : définir des questions compréhensibles sur les signes de déshydratation et les circonstances imposant une consultation immédiate dans le parcours `acute_diarrhea`. Ne pas assimiler ce syndrome à un diagnostic de choléra.
- [OMS — Dengue](https://www.who.int/news-room/fact-sheets/detail/dengue-and-severe-dengue) : la fiche décrit notamment les douleurs abdominales sévères, vomissements persistants et respiration rapide comme signes d'alerte dans le contexte de la dengue. Proposition à examiner : pertinence de ces questions dans un parcours fébrile local. Leur extension aux codes `fever_only`, `fever_rash` ou `fever_cough` n'est **pas validée** et n'est pas activée.

La correspondance signe → syndrome → âge → niveau constitue une décision clinique restant à approuver. Aucun seuil numérique, médicament ni diagnostic n'est ajouté. Aucune règle pédiatrique n'est étendue aux adultes. L'absence d'un signe d'alerte ne justifie pas automatiquement un niveau faible.

## Validation nécessaire avant activation

Le référent sanitaire doit fournir et approuver : questions exactes par syndrome, groupes d'âge applicables (une tranche qui chevauche une limite clinique doit être traitée explicitement), combinaisons de réponses, priorités, trois niveaux et consignes, références institutionnelles adéquates au contexte local et identifiant de validation/version. Une donnée clinique absente du contrat ne doit pas être déduite : discuter d'abord une évolution commune si elle est indispensable.

La consigne haute imposée est : « Rendez-vous sans attendre au centre de santé le plus proche ou appelez les secours. » La mention systématique est : « Cet outil ne pose pas de diagnostic. »

## Configuration technique

`ORIENTATION_RULES_PATH` pointe par défaut vers `config/orientation.json`. Le service charge et valide ce fichier une seule fois à sa création ; une configuration illisible ou incohérente empêche le démarrage. Aucun téléchargement au runtime. Pour activer une version réellement approuvée, fournir un fichier conforme à `RuleSet` dans `app/services/orientation.py`, avec :

- `version`, `status: approved`, `approval_reference` documentée et `source_urls` ;
- `questions`: `{key, label, syndrome_codes}` ; toutes les questions du syndrome sont obligatoires, aucune clé supplémentaire ;
- `levels`: trois `{code, label, message}`, code `low`, `moderate`, `high` ;
- `rules`: `{priority, description, level, syndrome_codes, age_groups, answers}` ; `answers` est une conjonction non vide de booléens. Les règles sont parcourues par priorité numérique croissante ; la première concordance s'applique. Une combinaison ou un âge non couvert produit 503, jamais une classification de secours.

La présence de `approval_reference` est une traçabilité de configuration, pas une certification automatique. Ne pas passer `status` à `approved` avant la validation humaine. Les règles fictives restent dans les fixtures de tests et le kit explicite `scripts/run_orientation_demo.py` (`demo_only`), jamais dans la configuration clinique normale.

## Publication au frontend

`GET /api/v1/orientation/rules` conserve les six champs du contrat. La version livrée est `pending-validation-1`, les listes actives sont vides ; l'en-tête `X-Orientation-Status` vaut `pending_validation`. Le corps n'ajoute pas de champ contractuel. Depuis la Mission 08, les descriptions publiées sont complétées automatiquement avec les conditions exécutables et triées selon la priorité du moteur. Après validation, l'affichage et le moteur utilisent le même fichier/version. Le frontend doit gérer 503 et ne pas annoncer un enregistrement réussi.

## Candidats de règles à soumettre au référent (non exécutables)

Ces candidats concernent seulement une orientation urgente ; ils ne définissent pas une classification complète. Population, vocabulaire, applicabilité aux syndromes et priorité sont à approuver avant toute traduction en configuration.

| Situation documentaire | Candidat d'orientation | Limite de transposition |
|---|---|---|
| Diarrhée aqueuse avec signes de déshydratation sévère décrits par l'OMS | Niveau élevé et consultation immédiate | Définir des questions observables et les âges ; pas d'assimilation automatique au choléra |
| Signes d'alerte décrits dans la fiche OMS dengue (douleurs abdominales sévères, vomissements persistants, respiration rapide) | Niveau élevé et consultation immédiate | Le contexte dengue ne valide pas leur généralisation aux syndromes fébriles de l'application |
| Difficulté respiratoire au repos décrite dans la fiche OMS COVID-19 | Niveau élevé et consultation immédiate | L'usage dans `fever_cough`, les mots compréhensibles et l'applicabilité par âge restent à valider |

Source complémentaire vérifiée : [OMS — COVID-19](https://www.who.int/news-room/fact-sheets/detail/coronavirus-disease-%28COVID-19%29). Elle recommande une prise en charge immédiate pour des symptômes sévères, dont une difficulté respiratoire au repos. Ce candidat documentaire ne pose pas de diagnostic de COVID-19. Il n'est pas ajouté aux règles actives (elles sont vides).

Les niveaux faible et modéré restent sans règle proposée opérationnelle : ces seules fiches ne permettent pas de déduire un arbre complet de triage adapté aux quatre syndromes. Une réponse négative aux candidats ci-dessus ne signifie donc pas « faible ».
