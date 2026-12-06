import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../data/map_models.dart';

/// Correspondance entre les niveaux du contrat et les couleurs du design
/// system (celles des planches « Résultat » et « Règles »).
///
/// Seuls `low`, `moderate` et `high` sont colorés : une localité sans niveau
/// publié reste grise et n'est jamais présentée comme rassurante.
abstract final class MapVigilance {
  static const unknown = Color(0xFFA9B8C6);
  static const low = Color(0xFF1F7A3A);
  static const moderate = Color(0xFFF5A524);
  static const high = VigieColors.redDeep;

  static Color color(String? level) => switch (level) {
    'low' => low,
    'moderate' => moderate,
    'high' => high,
    _ => unknown,
  };

  /// Libellé du serveur s'il est fourni, sinon celui des planches.
  static String label(MapLocalityHealth locality) =>
      locality.vigilanceLabel ??
      switch (locality.vigilanceLevel) {
        'low' => 'Faible',
        'moderate' => 'Modéré',
        'high' => 'Élevé',
        _ => 'Aucune information sanitaire disponible',
      };

  static const legend = <(String, Color)>[
    ('Faible', low),
    ('Modéré', moderate),
    ('Élevé', high),
    ('Sans information', unknown),
  ];
}
