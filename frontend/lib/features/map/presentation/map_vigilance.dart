import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../data/map_models.dart';

/// Correspondance entre les niveaux du contrat et les couleurs du design
/// system (celles des planches « Résultat » et « Règles »).
///
/// Même règle que le tableau de bord superviseur : une alerte validée met
/// la localité en rouge, une alerte en attente en orange, et l'absence
/// d'alerte en vert.
///
/// Le vert n'est utilisé que si le service a **publié** la carte : il
/// affirme « aucune alerte en cours ». Quand la carte est reconstruite
/// depuis le référentiel, l'absence de niveau ne veut dire que « on ne sait
/// pas » — la localité reste grise, on ne rassure pas sur une ignorance.
abstract final class MapVigilance {
  static const unknown = Color(0xFFA9B8C6);
  static const low = Color(0xFF1F7A3A);
  static const moderate = Color(0xFFF5A524);
  static const high = VigieColors.redDeep;

  static const calm = Color(0xFF1A8540);

  static Color color(String? level) => switch (level) {
    'low' => low,
    'moderate' => moderate,
    'high' => high,
    _ => unknown,
  };

  /// Couleur d'une localité de la carte, provenance comprise.
  static Color of(MapLocalityHealth locality) =>
      locality.isCalm ? calm : color(locality.vigilanceLevel);

  /// Libellé du serveur s'il est fourni, sinon celui des planches.
  static String label(MapLocalityHealth locality) =>
      locality.vigilanceLabel ??
      switch (locality.vigilanceLevel) {
        'low' => 'Faible',
        'moderate' => 'Modéré',
        'high' => 'Élevé',
        _ => locality.isCalm
            ? 'Pas d\'alerte'
            : 'Aucune information sanitaire disponible',
      };

  /// Légende adaptée à ce que la carte affiche réellement : inutile
  /// d'annoncer « Pas d'alerte » tant que rien n'est publié.
  static List<(String, Color)> legendFor({required bool published}) => [
    if (published) ('Pas d\'alerte', calm) else ('Faible', low),
    ('Modéré', moderate),
    ('Élevé', high),
    if (!published) ('Sans information', unknown),
  ];
}
