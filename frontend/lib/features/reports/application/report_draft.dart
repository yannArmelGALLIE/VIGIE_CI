import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/figures.dart';
import '../data/report_models.dart';

/// Choix proposés par « Depuis quand ? » (planche 3, question 2).
enum OnsetChoice {
  today('auj', "Aujourd'hui"),
  yesterday('hier', 'Hier'),
  other('autre', 'Autre jour');

  const OnsetChoice(this.id, this.label);

  final String id;
  final String label;
}

/// Brouillon de signalement partagé entre l'étape 1 (signes) et l'étape 2
/// (gravité), comme dans le prototype de la maquette.
class ReportDraftState {
  const ReportDraftState({
    this.syndrome,
    this.onset,
    this.customDate,
    this.ages = const {},
    this.sex,
    this.householdCount = 1,
    this.severity = const {},
    this.note = '',
    this.stepOneChecked = false,
    this.stepTwoChecked = false,
  });

  final Syndrome? syndrome;
  final OnsetChoice? onset;
  final DateTime? customDate;

  /// Plusieurs tranches d'âge peuvent être touchées dans un même foyer.
  /// Le contrat n'accepte qu'une valeur : c'est la plus jeune sélectionnée
  /// qui part dans `age_group`. Voir le README.
  final Set<AgeBucket> ages;
  final SexOption? sex;
  final int householdCount;

  /// Réponses aux questions de gravité : clé de question → oui / non.
  final Map<String, bool> severity;

  /// Description libre des signes absents de la liste. Elle n'est pas
  /// envoyée : le contrat `POST /reports` n'a pas de champ pour un texte
  /// libre, et il faudrait d'abord décider comment écarter les données
  /// personnelles. Voir le README.
  final String note;

  /// Vrai dès que le citoyen a appuyé sur « Continuer » avec un champ
  /// manquant : la maquette n'affiche les bordures rouges qu'à ce moment.
  final bool stepOneChecked;
  final bool stepTwoChecked;

  ReportDraftState copyWith({
    Syndrome? syndrome,
    OnsetChoice? onset,
    DateTime? customDate,
    Set<AgeBucket>? ages,
    SexOption? sex,
    int? householdCount,
    Map<String, bool>? severity,
    String? note,
    bool? stepOneChecked,
    bool? stepTwoChecked,
  }) => ReportDraftState(
    syndrome: syndrome ?? this.syndrome,
    onset: onset ?? this.onset,
    customDate: customDate ?? this.customDate,
    ages: ages ?? this.ages,
    sex: sex ?? this.sex,
    householdCount: householdCount ?? this.householdCount,
    severity: severity ?? this.severity,
    note: note ?? this.note,
    stepOneChecked: stepOneChecked ?? this.stepOneChecked,
    stepTwoChecked: stepTwoChecked ?? this.stepTwoChecked,
  );

  bool get onsetAnswered =>
      onset != null && (onset != OnsetChoice.other || customDate != null);

  /// Six réponses attendues à l'étape 1 ; la localité est déjà connue.
  int get answeredCount => [
    syndrome != null,
    onsetAnswered,
    true,
    ages.isNotEmpty,
    sex != null,
    householdCount >= 1,
  ].where((answered) => answered).length;

  List<String> get missing => [
    if (syndrome == null) 'les signes',
    if (!onsetAnswered) 'la date',
    if (ages.isEmpty) 'l’âge',
    if (sex == null) 'le sexe',
  ];

  bool get stepOneValid => missing.isEmpty;

  /// Date d'apparition déduite du choix, en date locale.
  DateTime? get onsetDate {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    return switch (onset) {
      OnsetChoice.today => day,
      OnsetChoice.yesterday => day.subtract(const Duration(days: 1)),
      OnsetChoice.other => customDate,
      null => null,
    };
  }

  int answeredSeverity(List<OrientationQuestion> questions) =>
      questions.where((question) => severity.containsKey(question.key)).length;

  int yesSeverity(List<OrientationQuestion> questions) =>
      questions.where((question) => severity[question.key] == true).length;

  /// Aperçu du niveau tel que la maquette le calcule : 0 en attente, puis
  /// faible, modéré, élevé. Le niveau définitif reste celui du serveur.
  int previewLevel(List<OrientationQuestion> questions) {
    final answered = answeredSeverity(questions);
    if (answered == 0) return 0;
    final yes = yesSeverity(questions);
    if (yes == 0) return 1;
    if (yes == 1) return 2;
    return 3;
  }
}

class ReportDraft extends Notifier<ReportDraftState> {
  @override
  ReportDraftState build() => const ReportDraftState();

  void selectSyndrome(Syndrome syndrome) =>
      state = state.copyWith(syndrome: syndrome);

  void selectOnset(OnsetChoice choice) => state = ReportDraftState(
    syndrome: state.syndrome,
    onset: choice,
    customDate: choice == OnsetChoice.other ? state.customDate : null,
    ages: state.ages,
    sex: state.sex,
    householdCount: state.householdCount,
    severity: state.severity,
    stepOneChecked: state.stepOneChecked,
    stepTwoChecked: state.stepTwoChecked,
  );

  void selectCustomDate(DateTime date) =>
      state = state.copyWith(customDate: date);

  void toggleAge(AgeBucket age) => state = state.copyWith(
    ages: state.ages.contains(age)
        ? ({...state.ages}..remove(age))
        : {...state.ages, age},
  );

  /// Tranche envoyée au serveur : la plus jeune des tranches cochées.
  static AgeBucket? apiAge(Set<AgeBucket> ages) =>
      AgeBucket.all.where(ages.contains).firstOrNull;

  void selectSex(SexOption sex) => state = state.copyWith(sex: sex);

  void increment() => state = state.copyWith(
    householdCount: state.householdCount >= 30 ? 30 : state.householdCount + 1,
  );

  void decrement() => state = state.copyWith(
    householdCount: state.householdCount <= 1 ? 1 : state.householdCount - 1,
  );

  void answerSeverity(String key, bool value) =>
      state = state.copyWith(severity: {...state.severity, key: value});

  void writeNote(String note) => state = state.copyWith(note: note);

  void markStepOneChecked() => state = state.copyWith(stepOneChecked: true);

  void markStepTwoChecked() => state = state.copyWith(stepTwoChecked: true);

  void reset() => state = const ReportDraftState();
}

final reportDraftProvider = NotifierProvider<ReportDraft, ReportDraftState>(
  ReportDraft.new,
);
