/// Compte professionnel renvoyé par le service Auth.
///
/// Forme du contrat d'authentification : `{id, username, role, district_id,
/// locality_id}`. Aucun mot de passe n'est stocké ni transporté ici.
class AscUser {
  const AscUser({
    required this.id,
    required this.username,
    required this.role,
    this.fullName,
    this.districtId,
    this.localityId,
  });

  final String id;
  final String username;

  /// `asc`, `supervisor`, `admin`… L'application mobile n'ouvre son espace
  /// professionnel qu'au rôle `asc` ; les autres rôles ont leurs propres
  /// outils.
  final String role;

  /// Le contrat ne prévoit pas de nom complet ; il est lu s'il arrive.
  final String? fullName;
  final String? districtId;
  final String? localityId;

  bool get isAsc => role == 'asc';

  factory AscUser.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('User payload must be an object.');
    }
    final id = json['id'];
    final username = json['username'];
    final role = json['role'];
    if (id is! String || username is! String || role is! String) {
      throw const FormatException(
        'User payload must include id, username and role.',
      );
    }
    return AscUser(
      id: id,
      username: username,
      role: role,
      fullName: json['full_name'] is String
          ? json['full_name'] as String
          : null,
      districtId: json['district_id'] is String
          ? json['district_id'] as String
          : null,
      localityId: json['locality_id'] is String
          ? json['locality_id'] as String
          : null,
    );
  }
}

/// Réponse de `POST /auth/login`.
class AscCredentials {
  const AscCredentials({
    required this.accessToken,
    required this.user,
    this.expiresIn,
  });

  final String accessToken;
  final AscUser user;

  /// Durée de validité annoncée, en secondes.
  final int? expiresIn;

  factory AscCredentials.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Login response must be an object.');
    }
    final token = json['access_token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('Login response must include a token.');
    }
    return AscCredentials(
      accessToken: token,
      user: AscUser.fromJson(json['user']),
      expiresIn: json['expires_in'] is int ? json['expires_in'] as int : null,
    );
  }
}

/// Signalement tel que `GET /reports` le renvoie.
///
/// Le contrat précise : aucune donnée identifiante du déclarant.
class AscReport {
  const AscReport({
    required this.id,
    required this.syndromeId,
    required this.localityId,
    required this.onsetDate,
    required this.createdAt,
    required this.vigilanceLevel,
    this.ageGroup,
    this.sex,
    this.householdCount,
    this.source,
    this.status,
    this.severityAnswers = const {},
  });

  final String id;
  final String syndromeId;
  final String localityId;
  final String onsetDate;
  final DateTime createdAt;
  final String vigilanceLevel;
  final String? ageGroup;
  final String? sex;
  final int? householdCount;
  final String? source;

  /// Le contrat ne prévoit pas encore d'état de traitement : lu s'il arrive.
  final String? status;
  final Map<String, bool> severityAnswers;

  factory AscReport.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Report entry must be an object.');
    }
    final id = json['id'];
    final syndromeId = json['syndrome_id'];
    final localityId = json['locality_id'];
    final onsetDate = json['onset_date'];
    final createdAt = json['created_at'];
    final level = json['vigilance_level'];
    if (id is! String ||
        syndromeId is! String ||
        localityId is! String ||
        onsetDate is! String ||
        createdAt is! String ||
        level is! String) {
      throw const FormatException('Report entry is malformed.');
    }
    final answers = json['severity_answers'];

    return AscReport(
      id: id,
      syndromeId: syndromeId,
      localityId: localityId,
      onsetDate: onsetDate,
      createdAt: DateTime.tryParse(createdAt) ?? DateTime.now(),
      vigilanceLevel: level,
      ageGroup: json['age_group'] is String
          ? json['age_group'] as String
          : null,
      sex: json['sex'] is String ? json['sex'] as String : null,
      householdCount: json['household_count'] is int
          ? json['household_count'] as int
          : null,
      source: json['source'] is String ? json['source'] as String : null,
      status: json['status'] is String ? json['status'] as String : null,
      severityAnswers: answers is Map<String, dynamic>
          ? {
              for (final entry in answers.entries)
                if (entry.value is bool) entry.key: entry.value as bool,
            }
          : const {},
    );
  }
}

/// Page renvoyée par `GET /reports`.
///
/// Le service répond `{items, total, page, page_size, total_pages}` et non un
/// tableau brut : confirmé par l'équipe backend le 6 décembre 2026.
class AscReportsPage {
  const AscReportsPage({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  final List<AscReport> items;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  factory AscReportsPage.fromJson(Object? json) {
    if (json is! Map<String, dynamic> || json['items'] is! List<dynamic>) {
      throw const FormatException('Reports page must contain an items array.');
    }
    int number(String key, int fallback) =>
        json[key] is int ? json[key] as int : fallback;

    final items = (json['items'] as List<dynamic>)
        .map(AscReport.fromJson)
        .toList(growable: false);

    return AscReportsPage(
      items: items,
      total: number('total', items.length),
      page: number('page', 1),
      pageSize: number('page_size', items.length),
      totalPages: number('total_pages', 1),
    );
  }
}
