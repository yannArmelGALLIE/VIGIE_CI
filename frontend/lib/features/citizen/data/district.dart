class District {
  const District({required this.id, required this.name});

  final String id;
  final String name;

  factory District.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('District entry must be an object.');
    }

    final id = json['id'];
    final name = json['name'];
    if (id is! String || name is! String) {
      throw const FormatException(
        'District entry must include id and name strings.',
      );
    }

    return District(id: id, name: name);
  }
}
