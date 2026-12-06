class Locality {
  const Locality({
    required this.id,
    required this.name,
    required this.districtId,
  });

  final String id;
  final String name;
  final String districtId;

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

    return Locality(id: id, name: name, districtId: districtId);
  }
}
