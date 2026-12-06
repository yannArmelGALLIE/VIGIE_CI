/// Données sanitaires publiées d'une localité, pour la carte citoyenne.
///
/// Le contrat d'API ne décrit pour l'instant `GET /map/localities` que comme
/// une route bonus réservée au superviseur. La forme exacte d'une route
/// publique reste donc à valider avec l'équipe backend : la lecture ci-dessous
/// est volontairement tolérante, et tout champ absent devient `null` plutôt
/// qu'une valeur inventée.
class MapLocalityHealth {
  const MapLocalityHealth({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.districtName,
    this.vigilanceLevel,
    this.vigilanceLabel,
    this.updatedAt,
    this.preventionTitles = const [],
    this.published = false,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String? districtName;

  /// `low`, `moderate` ou `high` : les trois seuls niveaux du contrat.
  /// `null` quand le serveur ne publie rien pour cette localité.
  final String? vigilanceLevel;

  /// Libellé du niveau tel que le serveur l'écrit, s'il le fournit.
  final String? vigilanceLabel;

  final DateTime? updatedAt;

  /// Titres des messages de prévention publiés pour la zone.
  final List<String> preventionTitles;

  /// Vrai quand la donnée vient de la carte publiée par le service.
  ///
  /// Ce drapeau change le sens d'un niveau absent : publié, il signifie
  /// « aucune alerte en cours » ; reconstruit depuis le référentiel, il
  /// signifie « on ne sait pas ». On ne rassure pas sur une ignorance.
  final bool published;

  bool get hasHealthData => vigilanceLevel != null;

  /// Zone sous surveillance, sans alerte en cours.
  bool get isCalm => published && vigilanceLevel == null;

  static const levels = {'low', 'moderate', 'high'};

  factory MapLocalityHealth.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Map locality entry must be an object.');
    }

    final id = json['id'] ?? json['locality_id'];
    final name = json['name'];
    final latitude = _toDouble(json['latitude'] ?? json['lat']);
    final longitude = json['longitude'] ?? json['lng'] ?? json['lon'];
    if (id is! String || name is! String || latitude == null) {
      throw const FormatException(
        'Map locality entry must include id, name and coordinates.',
      );
    }
    final lng = _toDouble(longitude);
    if (lng == null) {
      throw const FormatException('Map locality entry needs a longitude.');
    }

    final level = json['vigilance_level'];
    final updatedAt = json['updated_at'];
    final messages = json['prevention_messages'];

    return MapLocalityHealth(
      id: id,
      name: name,
      latitude: latitude,
      longitude: lng,
      districtName: json['district_name'] is String
          ? json['district_name'] as String
          : null,
      // Un niveau hors contrat n'est pas affiché comme un niveau connu.
      vigilanceLevel: level is String && levels.contains(level) ? level : null,
      vigilanceLabel: json['vigilance_label'] is String
          ? json['vigilance_label'] as String
          : null,
      updatedAt: updatedAt is String ? DateTime.tryParse(updatedAt) : null,
      // Donnée venue de la carte publiée : un niveau absent y signifie
      // « aucune alerte en cours », pas « on ne sait pas ».
      published: true,
      preventionTitles: messages is List<dynamic>
          ? messages
                .map(_messageTitle)
                .whereType<String>()
                .toList(growable: false)
          : const [],
    );
  }

  static double? _toDouble(Object? value) => switch (value) {
    final double value => value,
    final int value => value.toDouble(),
    final String value => double.tryParse(value),
    _ => null,
  };

  static String? _messageTitle(Object? entry) => switch (entry) {
    final String entry => entry,
    final Map<String, dynamic> entry when entry['title'] is String =>
      entry['title'] as String,
    _ => null,
  };
}
