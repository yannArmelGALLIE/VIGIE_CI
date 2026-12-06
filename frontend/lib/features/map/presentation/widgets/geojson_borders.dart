import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Frontières administratives lues dans un fichier GeoJSON de l'application.
///
/// Le fichier n'est pas fourni avec le dépôt : déposer un
/// `FeatureCollection` (Polygon ou MultiPolygon) sous `assets/geo/` et
/// indiquer son chemin ici. Tant qu'il est absent, la couche ne dessine rien
/// et le fond OpenStreetMap reste seul : aucune frontière n'est inventée.
class GeoJsonBorders {
  const GeoJsonBorders._();

  static const defaultAsset = 'assets/geo/ci_boundaries.geojson';

  /// Lit et convertit le fichier. Renvoie une liste vide s'il est absent ou
  /// illisible : la carte doit rester utilisable sans lui.
  static Future<List<Polygon>> load(
    AssetBundle bundle, {
    String asset = defaultAsset,
    Color borderColor = const Color(0x66157A35),
    double borderStrokeWidth = 1.2,
  }) async {
    final String raw;
    try {
      raw = await bundle.loadString(asset);
    } on Object {
      return const [];
    }

    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException {
      return const [];
    }
    if (parsed is! Map<String, dynamic>) return const [];

    final features = parsed['features'];
    if (features is! List<dynamic>) return const [];

    final polygons = <Polygon>[];
    for (final feature in features) {
      if (feature is! Map<String, dynamic>) continue;
      final geometry = feature['geometry'];
      if (geometry is! Map<String, dynamic>) continue;
      final type = geometry['type'];
      final coordinates = geometry['coordinates'];
      if (coordinates is! List<dynamic>) continue;

      final rings = switch (type) {
        'Polygon' => [coordinates],
        'MultiPolygon' => coordinates,
        _ => const <dynamic>[],
      };
      for (final polygon in rings) {
        if (polygon is! List<dynamic> || polygon.isEmpty) continue;
        final points = _ring(polygon.first);
        if (points.length < 3) continue;
        polygons.add(
          Polygon(
            points: points,
            borderColor: borderColor,
            borderStrokeWidth: borderStrokeWidth,
            color: const Color(0x0A157A35),
          ),
        );
      }
    }
    return polygons;
  }

  /// Un anneau GeoJSON est une suite de `[longitude, latitude]`.
  static List<LatLng> _ring(Object? ring) {
    if (ring is! List<dynamic>) return const [];
    final points = <LatLng>[];
    for (final point in ring) {
      if (point is! List<dynamic> || point.length < 2) continue;
      final longitude = point[0];
      final latitude = point[1];
      if (longitude is num && latitude is num) {
        points.add(LatLng(latitude.toDouble(), longitude.toDouble()));
      }
    }
    return points;
  }
}
