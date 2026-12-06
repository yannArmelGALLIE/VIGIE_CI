import '../../citizen/data/locality.dart';

class Syndrome {
  const Syndrome({required this.id, required this.code, required this.name});

  final String id;
  final String code;
  final String name;

  factory Syndrome.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Syndrome entry must be an object.');
    }

    final id = json['id'];
    final code = json['code'];
    final name = json['name'];
    if (id is! String || code is! String || name is! String) {
      throw const FormatException(
        'Syndrome entry must include id, code, and name strings.',
      );
    }
    return Syndrome(id: id, code: code, name: name);
  }
}

class OrientationQuestion {
  const OrientationQuestion({
    required this.key,
    required this.label,
    required this.syndromeCodes,
  });

  final String key;
  final String label;
  final List<String> syndromeCodes;

  factory OrientationQuestion.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Orientation question must be an object.');
    }

    final key = json['key'];
    final label = json['label'];
    final syndromeCodes = json['syndrome_codes'];
    if (key is! String ||
        label is! String ||
        syndromeCodes is! List<dynamic> ||
        syndromeCodes.any((code) => code is! String)) {
      throw const FormatException('Orientation question is malformed.');
    }

    return OrientationQuestion(
      key: key,
      label: label,
      syndromeCodes: syndromeCodes.cast<String>(),
    );
  }
}

/// Niveau de vigilance décrit par le serveur (`levels` du contrat).
class OrientationLevel {
  const OrientationLevel({
    required this.code,
    required this.label,
    required this.message,
  });

  final String code;
  final String label;
  final String message;

  factory OrientationLevel.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Orientation level must be an object.');
    }

    final code = json['code'];
    final label = json['label'];
    final message = json['message'];
    if (code is! String || label is! String || message is! String) {
      throw const FormatException('Orientation level is malformed.');
    }
    return OrientationLevel(code: code, label: label, message: message);
  }
}

/// Règle de classement décrite par le serveur (`rules` du contrat).
class OrientationRule {
  const OrientationRule({
    required this.priority,
    required this.description,
    required this.level,
  });

  final int priority;
  final String description;
  final String level;

  factory OrientationRule.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Orientation rule must be an object.');
    }

    final priority = json['priority'];
    final description = json['description'];
    final level = json['level'];
    if (priority is! int || description is! String || level is! String) {
      throw const FormatException('Orientation rule is malformed.');
    }
    return OrientationRule(
      priority: priority,
      description: description,
      level: level,
    );
  }
}

class OrientationRules {
  const OrientationRules({
    required this.questions,
    this.levels = const [],
    this.rules = const [],
    this.version,
    this.disclaimer,
  });

  final List<OrientationQuestion> questions;

  /// Les champs ci-dessous sont facultatifs : le contrat les prévoit mais le
  /// service n'est pas encore implémenté, l'écran des règles s'adapte donc à
  /// leur absence.
  final List<OrientationLevel> levels;
  final List<OrientationRule> rules;
  final String? version;
  final String? disclaimer;

  /// Questions à poser pour un syndrome donné.
  ///
  /// Le service attache à chaque question les `syndrome_codes` concernés : on
  /// ne pose que celles-là, et on renvoie une réponse pour chacune. Une liste
  /// vide vaut « pour tous les syndromes ».
  List<OrientationQuestion> questionsFor(String? syndromeCode) =>
      syndromeCode == null
      ? questions
      : questions
            .where(
              (question) =>
                  question.syndromeCodes.isEmpty ||
                  question.syndromeCodes.contains(syndromeCode),
            )
            .toList(growable: false);

  /// Règles associées à un niveau, triées par priorité croissante.
  List<OrientationRule> rulesFor(String levelCode) {
    final matching =
        rules.where((rule) => rule.level == levelCode).toList(growable: false)
          ..sort((left, right) => left.priority.compareTo(right.priority));
    return matching;
  }

  factory OrientationRules.fromJson(Object? json) {
    if (json is! Map<String, dynamic> || json['questions'] is! List<dynamic>) {
      throw const FormatException(
        'Orientation rules must contain a questions array.',
      );
    }

    final levels = json['levels'];
    final rules = json['rules'];
    final version = json['version'];
    final disclaimer = json['disclaimer'];
    if ((levels != null && levels is! List<dynamic>) ||
        (rules != null && rules is! List<dynamic>) ||
        (version != null && version is! String) ||
        (disclaimer != null && disclaimer is! String)) {
      throw const FormatException('Orientation rules are malformed.');
    }

    return OrientationRules(
      questions: (json['questions'] as List<dynamic>)
          .map(OrientationQuestion.fromJson)
          .toList(growable: false),
      levels: levels == null
          ? const []
          : (levels as List<dynamic>)
                .map(OrientationLevel.fromJson)
                .toList(growable: false),
      rules: rules == null
          ? const []
          : (rules as List<dynamic>)
                .map(OrientationRule.fromJson)
                .toList(growable: false),
      version: version as String?,
      disclaimer: disclaimer as String?,
    );
  }
}

class ReportRequest {
  const ReportRequest({
    required this.syndromeId,
    required this.localityId,
    required this.onsetDate,
    required this.ageGroup,
    required this.sex,
    required this.householdCount,
    required this.severityAnswers,
  });

  final String syndromeId;
  final String localityId;
  final String onsetDate;
  final String ageGroup;
  final String sex;
  final int householdCount;
  final Map<String, bool> severityAnswers;

  Map<String, Object> toJson() => {
    'syndrome_id': syndromeId,
    'locality_id': localityId,
    'onset_date': onsetDate,
    'age_group': ageGroup,
    'sex': sex,
    'household_count': householdCount,
    'severity_answers': severityAnswers,
  };
}

class ReportResult {
  const ReportResult({
    required this.id,
    required this.vigilanceLevel,
    required this.orientationMessage,
    required this.disclaimer,
    this.vigilanceIndex,
  });

  final String id;
  final String vigilanceLevel;
  final String orientationMessage;
  final String disclaimer;

  /// Indice de 0 à 100 affiché par le moniteur.
  ///
  /// Le contrat ne le prévoit pas encore : il est lu s'il arrive
  /// (`vigilance_index`), sinon le moniteur affiche « — » plutôt qu'un
  /// chiffre inventé.
  final int? vigilanceIndex;

  /// Position de l'aiguille sur le cadran, de 0 à 100.
  ///
  /// Le serveur décide du niveau ; le cadran ne fait que le montrer. Quand
  /// il publie un indice précis, on l'affiche tel quel. Sinon on retombe
  /// sur les trois repères de la maquette, qui ne sont pas une mesure mais
  /// une façon de dessiner « faible », « modéré » ou « élevé ».
  int get gaugeValue =>
      vigilanceIndex ??
      switch (vigilanceLevel) {
        'low' => 28,
        'moderate' => 62,
        _ => 91,
      };

  String get vigilanceLabel => switch (vigilanceLevel) {
    'low' => 'Vigilance faible',
    'moderate' => 'Vigilance modérée',
    'high' => 'Vigilance élevée',
    _ => throw StateError('Unsupported vigilance level: $vigilanceLevel'),
  };

  factory ReportResult.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Report response must be an object.');
    }

    final id = json['id'];
    final vigilanceLevel = json['vigilance_level'];
    final orientation = json['orientation'];
    if (id is! String ||
        vigilanceLevel is! String ||
        !const {'low', 'moderate', 'high'}.contains(vigilanceLevel) ||
        orientation is! Map<String, dynamic> ||
        orientation['message'] is! String ||
        orientation['disclaimer'] is! String) {
      throw const FormatException('Report response is malformed.');
    }

    final index = json['vigilance_index'] ?? orientation['index'];
    return ReportResult(
      id: id,
      vigilanceLevel: vigilanceLevel,
      orientationMessage: orientation['message'] as String,
      disclaimer: orientation['disclaimer'] as String,
      vigilanceIndex: index is int && index >= 0 && index <= 100 ? index : null,
    );
  }
}

class ReportCompletion {
  const ReportCompletion({required this.locality, required this.result});

  final Locality locality;
  final ReportResult result;
}
