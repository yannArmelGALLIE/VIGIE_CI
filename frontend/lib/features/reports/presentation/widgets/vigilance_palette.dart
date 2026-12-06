import 'package:material_ui/material_ui.dart';

/// Les trois niveaux du contrat. L'application n'en invente aucun autre.
enum VigilanceLevel { low, moderate, high }

/// Couleurs et cadence associées à chaque niveau.
class VigilancePalette {
  const VigilancePalette({
    required this.accent,
    required this.page,
    required this.cardBorder,
    required this.label,
    required this.beat,
    required this.rhythm,
  });

  /// Couleur du niveau : cœur, chiffres du moniteur, nom du niveau.
  final Color accent;

  /// Fond de l'écran.
  final Color page;

  /// Bordure des cartes de conduite à tenir.
  final Color cardBorder;

  /// Nom du niveau, tel qu'il s'affiche.
  final String label;

  /// Intervalle entre deux battements.
  final Duration beat;

  /// Texte de la pastille de rythme.
  final String rhythm;

  static const _low = VigilancePalette(
    accent: Color(0xFF2F9E44),
    page: Color(0xFFE8F6EC),
    cardBorder: Color(0xFFBFE5C9),
    label: 'Faible',
    beat: Duration(milliseconds: 1000),
    rhythm: 'Rythme normal',
  );

  static const _moderate = VigilancePalette(
    accent: Color(0xFFE6A400),
    page: Color(0xFFFFF5D9),
    cardBorder: Color(0xFFF6E1A6),
    label: 'Modérée',
    beat: Duration(milliseconds: 680),
    rhythm: 'Rythme accéléré',
  );

  static const _high = VigilancePalette(
    accent: Color(0xFFD62828),
    page: Color(0xFFFDE7E4),
    cardBorder: Color(0xFFF3B9B9),
    label: 'Élevée',
    beat: Duration(milliseconds: 380),
    rhythm: 'Rythme très rapide',
  );

  static VigilancePalette of(VigilanceLevel level) => switch (level) {
    VigilanceLevel.low => _low,
    VigilanceLevel.moderate => _moderate,
    VigilanceLevel.high => _high,
  };

  /// Traduit le code du serveur. Un code inconnu n'est jamais interprété.
  static VigilanceLevel? fromCode(String code) => switch (code) {
    'low' => VigilanceLevel.low,
    'moderate' => VigilanceLevel.moderate,
    'high' => VigilanceLevel.high,
    _ => null,
  };
}
