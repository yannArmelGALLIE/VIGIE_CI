# Mission 08 — dossier à soumettre au référent sanitaire

Date : 5 décembre 2026. **Propositions documentaires, aucune approbation clinique.**
Le moteur est déterministe ; il ne diagnostique pas. Les essais automatisés utilisent des scénarios fictifs.
La configuration normale `config/orientation.json` reste inchangée, vide et `pending_validation`.
Le candidat [orientation.candidate.json](proposals/orientation.candidate.json) est séparé, non chargé par défaut et lui-même `pending_validation`.
Il ne suffit pas de changer son statut : ce sous-ensemble incomplet ne constitue pas un protocole utilisable.

## 1. Périmètre et documents examinés

Code actuel des Missions 01–07, moteur, signalements, modèles, schémas, routes, fixtures et kit `demo_only` examinés avant intervention. Les trois contrats de l'archive locale `VIGIE_CI_Contrats_Techniques.zip` ont été relus. Leur statut est « proposition à valider » ; ils ne contiennent aucun protocole clinique approuvé. Aucun cahier des charges officiel complet distinct n'a été retrouvé dans les emplacements inspectés : la clause P-O2 reproduite dans la demande est la référence disponible, sans prétendre avoir relu le document intégral. Faire confirmer la conformité sur l'original avant la recette finale.

Les référentiels districts/régions et localities/villes, leurs UUID, Auth, frontend, secrets, bases existantes et migrations actives sont préservés. Les informations historiques du README sur l'absence d'Identity décrivent les anciennes missions, pas l'intégration actuelle annoncée par l'équipe.

## 2. Sources réellement consultées

Consultation le 05/12/2026. « Accessible » signifie contenu examiné, pas validation de son applicabilité au produit. Les limites d'accès aux documents intégraux sont explicites.

| Réf. / lien | Population et contexte | Lecture et limite de transposition |
|---|---|---|
| S1 — [OMS, Caring for the sick child in the community, 2011](https://www.who.int/publications/i/item/9789241548045) | Agents communautaires formés ; enfants de 2 à 59 mois | Notice accessible, manuel lié non récupérable lors de cette recherche. Ne couvre ni nouveau-nés ni adultes ; la notice seule ne permet pas un arbre de classement. |
| S2 — [OMS Afrique, SIMR, 3e édition](https://www.afro.who.int/fr/publications/guide-technique-pour-la-surveillance-integree-de-la-maladie-et-la-riposte-dans-la) | Surveillance des maladies et organisation de la riposte | Page accessible, PDF lié non récupérable. Une définition de surveillance n'est pas une décision individuelle d'orientation. Aucune règle clinique extraite. |
| S3 — [OMS, IMCI distance learning course, 2014, ISBN 9789241506823](https://www.who.int/publications-detail-redirect/9789241506823) | Formation des professionnels à la prise en charge de l'enfant | Notice accessible ; modules liés non récupérables. Cette référence est un cours à distance, pas le livret national ivoirien. Ne pas présenter la notice comme une validation de nos questions. |
| S4 — [OMS, Interagency Integrated Triage Tool](https://www.who.int/tools/triage) | Triage dans une structure de soins ; séparation moins de 12 ans / 12 ans et plus | Page et fiches suivantes accessibles. Les catégories de priorité en établissement ne sont pas automatiquement les niveaux communautaires de VIGIE CI. |
| S4a — [IITT ≥12 ans, PDF p.1](https://cdn.who.int/media/docs/default-source/integrated-health-services-(ihs)/csy/iitt/iitt_adult.pdf) | Patients de 12 ans et plus, évalués au point de soins | Rubrique rouge : absence de réaction, convulsions en cours notamment. Rubrique jaune : éruption récente s'aggravant en quelques heures ou peau qui se détache. Le classement non urgent exige aussi l'évaluation des signes vitaux : réponses négatives au questionnaire insuffisantes. |
| S4b — [IITT <12 ans, PDF p.1](https://cdn.who.int/media/docs/default-source/integrated-health-services-(ihs)/csy/iitt/iitt_pediatric.pdf) | Enfants de moins de 12 ans ; triage professionnel | Les critères dépendent notamment de l'âge et de l'examen. Les très jeunes nourrissons ont des critères particuliers. Impossible de représenter fidèlement tout l'algorithme avec les deux tranches enfant actuelles. |
| S4c — [IITT, carte de référence, p.1](https://cdn.who.int/media/docs/default-source/integrated-health-services-(ihs)/csy/iitt/iitt_reference-card09165e1c-0df5-472d-ab53-45506191a7bd.pdf) | Signes de détresse respiratoire distincts adulte/enfant | Fiche accessible. Difficulté à parler et effort respiratoire figurent parmi les observations ; l'évaluation et les formulations grand public doivent être validées. Ne pas transformer une respiration simplement « différente » en diagnostic. |
| S5 — [OMS/CICR, Basic Emergency Care, 2018](https://www.who.int/publications/i/item/basic-emergency-care-approach-to-the-acutely-ill-and-injured) | Soignants de premier contact, urgences, ressources limitées | Notice accessible, manuel lié non récupérable. Approche structurée des urgences ; ne fournit pas par sa seule notice un questionnaire communautaire validé. Aucun traitement transposé. |
| S6 — [OMS, Choléra, rubrique symptômes](https://www.who.int/news-room/fact-sheets/detail/cholera) | Information sur le choléra ; diarrhée et déshydratation | Fiche accessible. Justifie l'examen des difficultés d'hydratation, pas l'assimilation de toute diarrhée au choléra ni une règle autonome par âge. |
| S7 — [OMS, Dengue et dengue sévère, rubrique symptômes](https://www.who.int/news-room/fact-sheets/detail/dengue-and-severe-dengue) | Information sur la dengue et ses signes d'alerte | Fiche accessible. Vomissements persistants, douleurs abdominales sévères et aggravation peuvent motiver une évaluation urgente dans ce contexte. Pas de généralisation automatique à toute fièvre ou éruption. |
| S8 — [Côte d'Ivoire, Livret de tableaux PCIMNE, avril 2015](https://platform.who.int/docs/default-source/mca-documents/policy-documents/operational-guidance/CIV-CH-20-01-OPERATIONALGUIDANCE-2015-fra-IMNCI-Chart-Booklet.pdf) | Ministère ivoirien, agents de santé, enfants de moins de cinq ans, tableaux séparés selon l'âge | PDF accessible, couverture et sections d'évaluation examinées. Pages PDF 3–5 et 9 : danger général, distinction nourrisson/enfant. Incapacité à boire/téter et vomissement de tout apport justifient une proposition pédiatrique. Validité nationale actuelle et adaptation communautaire à confirmer ; aucune prescription reprise. |
| S9 — [PNLP Côte d'Ivoire, directives et stratégies](https://www.pnlpcotedivoire.org/directives-politiques-et-strategiques/) | Programme national de lutte contre le paludisme | Page institutionnelle accessible ; aucun protocole complet de triage des quatre syndromes extrait. Une stratégie nationale ne valide pas notre classification. |

Les sources primaires accessibles justifient des sujets de questions, mais aucune ne valide directement le parcours VIGIE CI. Les limites de population, l'examen nécessaire et les conditions de formation demeurent. Aucun document secondaire non officiel n'a servi à créer une règle.

## 3. Questions proposées, à faire approuver

Codes : **F**=`fever_only`, **E**=`fever_rash`, **T**=`fever_cough`, **D**=`acute_diarrhea`.
Chaque ligne est **NON VALIDÉE**, y compris celles du candidat JSON. Les libellés sont des propositions rédactionnelles, pas des citations. Le répondant peut être un accompagnant. Ne pas provoquer un signe pour répondre, ni faire boire pour tester une capacité.

| Clé stable / libellé proposé | Syndromes / population | Source précise | Limite et sort technique |
|---|---|---|---|
| `unresponsive` — « La personne ne réagit-elle pas quand on lui parle ? » | F,E,T,D ; source ≥12 ans ; candidat limité aux tranches 15 ans et plus | S4a p.1, rouge | Observable mais formulation à valider ; absence de réponse verbale n'est pas nécessairement absence de réaction. Inclus uniquement dans le candidat non activé. |
| `convulsions_now` — « La personne a-t-elle des convulsions en ce moment ? » | F,E,T,D ; mêmes âges | S4a p.1, rouge | Reconnaissance du signe par le public à vérifier, notamment vocabulaire/localisation. Inclus uniquement dans le candidat. |
| `breathing_prevents_speech` — « A-t-elle du mal à parler à cause de sa respiration ? » | T en priorité ; extension F,E,D à faire examiner ; ≥12 ans, tranches ≥15 techniquement disponibles | S4c p.1, adulte ; S4a rouge | Distinguer difficulté respiratoire, trouble de parole et capacité habituelle. Pas dans le JSON : ce libellé seul ne représente pas toute l'évaluation de détresse. |
| `cannot_drink_or_breastfeed` — « L'enfant n'arrive-t-il plus à boire ou à téter ? » | F,E,T,D ; 2–59 mois | S8, PDF p.3 et p.9 ; S1 pour contexte communautaire | `0-4` inclut les moins de deux mois : âge précis absent. Documentation seulement, aucune extrapolation à tous les enfants ou adultes. |
| `vomits_everything` — « L'enfant vomit-il tout ce qu'il boit ou mange ? » | F,E,T,D, particulièrement D ; 2–59 mois | S8, mêmes pages | Ne pas confondre avec un vomissement isolé. Âge précis manquant ; hors JSON. |
| `rash_worsening_hours` — « L'éruption s'aggrave-t-elle depuis quelques heures ? » | E ; ≥12 ans, tranches ≥15 seulement représentables sans ambiguïté | S4a p.1, jaune | L'aggravation de l'éruption seule ne permet pas d'exclure les critères prioritaires. Pas de règle modérée automatique ; hors JSON. |
| `persistent_vomiting` — « Les vomissements se répètent-ils ? » | F,E à étudier dans un contexte de suspicion de dengue ; pas une règle pour tout syndrome | S7, symptômes de gravité | Contexte, population et notion de persistance insuffisamment déterminés par le formulaire. Hors JSON ; le libellé ne suffit pas à reproduire la source. |

Pour D, les questions d'apport hydrique sont pertinentes à discuter mais on ne déduit ni déshydratation, ni choléra. Pour F, conscience et convulsions sont les seuls candidats encodés ; des questions spécifiques à la dengue ne deviennent pas automatiquement des règles de fièvre seule. Pour T, compléter l'évaluation respiratoire avec le référent ; pour E, distinguer urgence et aggravation cutanée. Cette distinction entre questions communes et spécifiques ne vaut pas approbation de leur emploi.

## 4. Matrice de règles à examiner

Les règles JSON expriment une conjonction exacte d'égalités booléennes ; priorité numérique croissante, première correspondance. Tous les champs de réponse du syndrome restent obligatoires avant classement. La priorité technique proposée ci-dessous ne prétend pas hiérarchiser médicalement deux urgences.

| Proposition / priorité | Conditions exactes et population | Niveau proposé / justification | Incertitudes, exclusions |
|---|---|---|---|
| C10 / 10 | F,E,T,D ; âge ∈ `15-24,25-44,45-64,65+` ; `unresponsive=true` ; autre réponse connue, vraie ou fausse | Élevé, à valider ; S4a, rouge | Transposition hors établissement et libellé à approuver. N'évalue aucun autre danger. |
| C20 / 20 | Mêmes syndromes/âges ; `convulsions_now=true` ; autre réponse connue | Élevé, à valider ; S4a, rouge | Si C10 correspond aussi, même niveau/message ; pas de conflit. |
| P30 / priorité clinique à définir | Enfant 2–59 mois et incapacité de boire/téter OU vomissement de tout apport | Élevé proposé ; S8, danger général | Non encodable avec `0-4` seul ; ni nouveau-né ni adulte extrapolés. Hors JSON. |
| R30 / priorité à définir | Signes de détresse respiratoire à caractériser, contexte T, population à préciser | Élevé proposé ; S4a/S4c | Une question vague ne suffit pas ; pas de combinaison booléenne définitive, hors JSON. |
| E40 / après exclusion clinique des urgences | ≥12 ans, E, aggravation récente de l'éruption, évaluation complète des critères plus prioritaires | Modéré à discuter ; S4a jaune | Les négatifs nécessaires et les signes vitaux ne sont pas disponibles. Règle inexécutable, hors JSON. |
| D40 / priorité à définir | Signes d'alerte dans contexte dengue à confirmer | Élevé à discuter ; S7 | Diagnostic/contexte non recueilli ; ne pas inférer depuis F ou E. Hors JSON. |
| L50 / aucune règle | Toutes les réponses encodées négatives | **Aucun classement** | Pas de preuve pour « faible » ; 503. Une règle faible exige une nouvelle proposition clinique explicite. |

Seules C10 et C20 sont représentées dans le candidat. Les trois niveaux y ont un texte proposé, mais aucun niveau faible/modéré n'est calculable. Les sources ne permettent pas ici de livrer une classification complète et sûre.

### Conflits et trous de couverture

- Le chargeur refuse les priorités dupliquées et une règle de niveau inférieur précédant une règle supérieure lorsque leurs syndromes, âges et conditions peuvent se recouper. Les règles disjointes restent permises. Cela vérifie la cohérence logique, pas la pertinence médicale.
- `0-4` mélange nouveau-nés, jeunes nourrissons et 2–59 mois ; `5-14` traverse la limite IITT de 12 ans. Aucun âge exact ne peut être déduit. Tout moins de 15 ans est donc hors des deux candidats encodés, sans conclure à une absence d'urgence.
- Âge inconnu, grossesse, situations particulières, état habituel, durée précise, signes vitaux et examen ne sont pas recueillis. Ni `sex` ni la tranche d'âge ne permettent de les inférer.
- Une réponse manquante, `null`, chaîne, nombre ou clé supplémentaire est rejetée (422) ; « inconnu » n'est jamais `false`. Le contrat ne représente actuellement que vrai/faux. Un parcours « je ne sais pas » nécessite un accord produit/clinique et éventuellement une évolution commune.
- Une combinaison ou tranche non couverte donne 503, sans insertion. Même une réponse positive accompagnée d'une autre réponse manquante est rejetée avant classement : limitation à résoudre avec le référent et le frontend avant usage clinique. Le parcours ne doit pas retarder une demande d'aide pendant un questionnaire.
- Le JSON ne porte pas de portée d'âge par question ; seules les règles portent l'âge. Une évolution des questions pédiatriques ne doit pas être bricolée en inventant des réponses pour les questions inapplicables.
- Ni un score, ni une température, ni un délai de consultation ne sont ajoutés. Les alertes statistiques restent distinctes de cette orientation individuelle.

## 5. Textes des trois niveaux — rédaction proposée

Ces textes sont à approuver avec les conditions qui déclencheront chaque niveau. Ils n'activent aucune règle.

| Niveau | Conduite proposée |
|---|---|
| Faible | Ce niveau ne garantit pas l'absence de danger. Si votre état vous inquiète ou change, demandez conseil à un professionnel de santé. |
| Modéré | Contactez un professionnel de santé pour une évaluation de votre situation. |
| Élevé | Rendez-vous sans attendre au centre de santé le plus proche ou appelez les secours. |

Afficher pour chacun, sans altération : **Cet outil ne pose pas de diagnostic.** Aucun médicament, dosage ou traitement. Le moteur retourne message et disclaimer séparément selon le contrat ; l'interface doit afficher les deux. Le texte élevé est imposé par la clause P-O2 fournie.

## 6. Comportement technique et frontend

`GET /api/v1/orientation/rules` conserve exactement `{version, source_urls, questions, levels, rules, disclaimer}`. Chaque règle publique conserve `{priority, description, level}`. Sa description inclut désormais les conditions exécutées (syndromes, âges, réponses ET) générées à partir des champs JSON ; l'ordre publié est celui du moteur. Les clés techniques se lisent avec les libellés de `questions`. Ne pas analyser cette phrase pour refaire un moteur côté client : le serveur reste autoritaire. Afficher descriptions comme texte, pas HTML.

`POST /api/v1/reports` conserve son corps, ses cinq champs de réponse et les contrôles JWT/périmètres. Aucun champ `orientation_version` n'est accepté du client. Charger les questions du syndrome, ne pas précocher non, conserver le message/disclaimer renvoyé ; ne pas calculer localement la vigilance. En cas de 422, permettre la correction sans inventer une réponse. En cas de 503, ne pas afficher de résultat faible ni de confirmation d'enregistrement ; informer que l'orientation n'est pas disponible. Les réponses inconnues et le parcours d'aide doivent faire l'objet d'une décision clinique explicite.

L'en-tête existant `X-Orientation-Status` distingue `pending_validation`, `approved` et `demo_only`. Vérifier sa visibilité CORS dans les clients réels : aucune configuration CORS n'a été modifiée ici. Le corps de démonstration porte également une mention de simulation ; ne pas dépendre uniquement de l'en-tête. Ne pas mettre en cache une version clinique sans stratégie d'invalidation ; recharger les règles lors d'un changement de version/reprise de session.

Le kit de démonstration conserve son statut distinct, ses questions fictives, les trois résultats explicites de simulation, ses restrictions de base et le vrai contrôle RS256. Son message haut volontairement fictif ne prétend pas être une consigne clinique approuvée. Aucun lancement du kit sur les bases existantes n'a été réalisé pendant cette mission. Les tests HTTP utilisent des clés temporaires et Identity de test : ils ne constituent pas une recette de bout en bout du frontend mobile/web ni une connexion au processus Auth réel.

## 7. Traçabilité : proposition, sans déploiement

Voir [la migration proposée](proposals/0003_orientation_version.py.example), volontairement **hors `migrations/versions/`**. `alembic upgrade head` continue donc à cibler `0002_surveillance_data`. Aucun changement ORM/API/seed actif ; aucune base existante migrée.

Proposition : `surveillance.reports.orientation_version VARCHAR(100) NULL`, sans défaut ni index, sans réécriture historique. La migration ajoute seulement cette colonne ; pas de table de règles, FK ou modification d'Identity. Les anciens enregistrements, seeds historiques et écritures de l'ancienne application restent NULL. Un downgrade supprimerait la traçabilité : sauvegarde et autorisation nécessaires.

| Composant | Évolution à coordonner après accord |
|---|---|
| SQLAlchemy `Report` | Ajouter `Mapped[str | None]`, longueur 100, nullable ; aucun défaut clinique. Vérifier la longueur de `RuleSet.version` au même déploiement. |
| `create_report` | Attribuer côté serveur la version exacte du moteur qui a calculé le résultat, dans la même transaction. Ni version reçue du client ni lecture ultérieure d'un fichier mutable. |
| Historique | Ne jamais attribuer `CANDIDATE-*` ou une version clinique supposée à un ancien signalement. Conserver NULL = non tracé. |
| Démonstration | Écritures futures du moteur fictif : identifiant explicitement `DEMO-*`. Les seeds non issus d'une évaluation restent NULL, ou un champ de provenance distinct à discuter. Ne pas confondre une version de générateur et une validation clinique. |
| Pydantic / API | `ReportCreate` continue à interdire le champ. Stockage interne possible sans modifier les réponses. Une exposition `str | null` dans GET/POST nécessiterait une évolution commune des contrats et tests des clients stricts. |
| Scripts locaux | `run_orientation_demo.py` et `dev_local/dev.py` vérifient actuellement exactement 0002 : adapter les vérifications au déploiement de 0003, sans les supprimer. Leur état actuel est conservé. |
| Déploiement | Après accord : migration DB d'abord, application compatible ensuite ; ancienne application fonctionne avec la colonne nullable. Nouvelle application ORM ne doit pas démarrer avant migration. |
| Audit | Archiver chaque JSON approuvé, référence d'approbation et empreinte SHA-256 ; ne jamais réutiliser une version pour un contenu différent. La colonne seule ne permet pas de reconstituer les règles si le fichier est perdu. |

Le test PostgreSQL applique les fonctions upgrade/downgrade de cette **proposition** dans une transaction isolée, contrôle NULL pour l'historique, compatibilité de l'ancienne écriture, absence de modification d'Identity et conservation de la version active 0002. Ce n'est pas une activation de la révision dans la chaîne Alembic.

## 8. Procédure avant activation clinique

1. Référent sanitaire identifié : confirmer les versions nationales applicables, le contexte communautaire, populations, termes compréhensibles, cas urgents et questions obligatoires. Documenter nom/fonction, date, version, périmètre et décision dans un support approuvé par l'équipe.
2. Résoudre les tranches d'âge, données absentes, réponses inconnues et règles faibles/modérées. Examiner explicitement chaque trou de couverture et le parcours d'aide. Faire une revue clinique distincte des tests logiciels, sans déclarer cette revue faite ici.
3. Relire le cahier officiel intégral et obtenir l'accord des équipes sur toute évolution des contrats. Tester l'interface réelle, affichage intégral des règles et trois consignes/disclaimer, traductions éventuelles, cache et CORS.
4. Produire un nouveau JSON complet/versionné effectivement approuvé ; documenter `approval_reference`. Le champ texte ne prouve pas à lui seul l'approbation. Ne pas activer tel quel le candidat incomplet livré ici.
5. Valider hors bases existantes, archiver JSON et empreinte, effectuer la recette humaine. Autoriser explicitement tout déploiement DB éventuel, puis mettre en œuvre le plan de traçabilité séparé si retenu.
6. Seulement après ces étapes : configurer `ORIENTATION_RULES_PATH` vers le fichier approuvé, redémarrer sous contrôle de l'équipe, vérifier GET/version/consignes et le parcours autorisé. Aucun rechargement réseau automatique. Prévoir retour au fichier pending pour suspendre les nouvelles orientations ; ne pas reclasser l'historique.

## 9. Statut P-O2

Réalisé techniquement : moteur JSON déterministe, validations de cohérence, priorités, publication des conditions effectives, formats REST inchangés, trois scénarios fictifs, protections normal/démo, dossier de sources/questions/candidats et proposition de traçabilité testable.

**P-O2 clinique reste partiel/non validé** : aucun référentiel complet approuvé, aucune règle faible/modérée justifiée, âges pédiatriques non résolus, validation des libellés/urgences et recette frontend humaine encore nécessaires. En mode normal la création reste indisponible tant que le classement n'est pas possible ; la démonstration n'est pas une preuve de validation sanitaire.
