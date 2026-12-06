class Locality {
  const Locality({
    required this.id,
    required this.name,
    required this.districtId,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String districtId;

  /// Coordonnées publiées par le référentiel. Absentes, la localité ne peut
  /// pas être placée sur la carte — on ne lui invente pas de position.
  final double? latitude;
  final double? longitude;

  bool get isLocated => latitude != null && longitude != null;

  factory Locality.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Locality entry must be an object.');
    }

    final id = json['id'];
    final name = json['name'];
    final districtId = json['district_id'];
    if (id is! String || name is! String || districtId is! String) {
      throw const FormatException(
        'Locality entry must include id, name, and district_id strings.',
      );
    }

    return Locality(
      id: id,
      name: name,
      districtId: districtId,
      latitude: _toDouble(json['latitude'] ?? json['lat']),
      longitude: _toDouble(json['longitude'] ?? json['lng'] ?? json['lon']),
    );
  }

  static double? _toDouble(Object? value) => switch (value) {
    final double value => value,
    final int value => value.toDouble(),
    final String value => double.tryParse(value),
    _ => null,
  };
}
