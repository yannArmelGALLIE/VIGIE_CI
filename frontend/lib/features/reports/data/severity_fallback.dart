import 'report_models.dart';

/// Questions de gravité de secours.
///
/// Le serveur reste la source de référence : dès que `GET
/// /orientation/rules` publie des questions, ce sont les siennes qui
/// s'affichent et celles-ci ne servent plus.
///
/// Elles ne prennent le relais que lorsque le service n'en publie aucune —
/// ce qui est le cas de l'instance déployée, en mode `pending_validation`.
/// Sans elles, l'étape 2 serait vide et le parcours s'arrêterait là.
///
/// Leur contenu vient du cahier des charges du projet, planche 4 : trois
/// signes de danger généraux, valables quel que soit le syndrome. Ce ne
/// sont pas des critères cliniques inventés par l'application, et **elles
/// ne servent à calculer aucun niveau** : les réponses partent au serveur,
/// qui décide seul.
const kFallbackSeverityQuestions = <OrientationQuestion>[
  OrientationQuestion(
    key: 'difficulty_breathing',
    label: 'La personne a-t-elle du mal à respirer ?',
    syndromeCodes: [],
  ),
  OrientationQuestion(
    key: 'extreme_weakness',
    label: 'Est-elle très faible ou ne peut-elle plus se lever ?',
    syndromeCodes: [],
  ),
  OrientationQuestion(
    key: 'convulsions',
    label: 'A-t-elle eu des convulsions ou perdu connaissance ?',
    syndromeCodes: [],
  ),
];
