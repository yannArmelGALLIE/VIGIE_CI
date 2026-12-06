import 'package:material_ui/material_ui.dart';

/// Jetons de design relevés dans la maquette « VIGIE CI — Maquettes profil
/// Citoyen ». Les valeurs reprennent exactement les couleurs, rayons et ombres
/// des planches.
abstract final class VigieColors {
  // Vert institutionnel
  static const green = Color(0xFF157A35);
  static const greenDark = Color(0xFF0F5C27);
  static const greenMid = Color(0xFF178A3A);
  static const greenAccent = Color(0xFF1F9D45);
  static const greenLight = Color(0xFF3FBF5C);

  /// Vert du tracé cardiaque du logotype, relevé sur le logo.
  static const pulseGreen = Color(0xFF1B9D3F);
  static const greenBright = Color(0xFF45C463);

  // Orange institutionnel
  static const orange = Color(0xFFF39200);
  static const orangeMid = Color(0xFFF5A524);
  static const orangeDeep = Color(0xFFF08700);
  static const orangeLight = Color(0xFFFFA94D);
  static const orangeText = Color(0xFFB45309);
  static const orangeTextDeep = Color(0xFF8A4B00);
  static const orangeTextDark = Color(0xFF6B3500);
  static const orangeSurface = Color(0xFFFFE7C2);
  static const orangeSurfaceSoft = Color(0xFFFFF0D6);

  // Texte
  static const ink = Color(0xFF13254B);
  static const inkSoft = Color(0xFF2A3650);
  static const slate = Color(0xFF4A5568);
  static const slateAlt = Color(0xFF5B6475);
  static const slateMuted = Color(0xFF8A94A6);
  static const slateFaint = Color(0xFFA9B4C2);

  // Rouge / alerte
  static const red = Color(0xFFE5484D);
  static const redDeep = Color(0xFFC62828);
  static const redText = Color(0xFFA3261C);
  static const redTextDeep = Color(0xFF7A1C15);
  static const redSurface = Color(0xFFFFE9E7);
  static const redSurfaceAlt = Color(0xFFFFE6E3);
  static const redBorder = Color(0xFFF2A49B);

  // Surfaces & bordures
  static const white = Color(0xFFFFFFFF);
  static const surface = Color(0xFFF6FAF7);
  static const surfaceAlt = Color(0xFFF4F8F6);
  static const surfaceSoft = Color(0xFFF6F8F7);
  static const greenSurface = Color(0xFFE6F4EA);
  static const greenSurfaceSoft = Color(0xFFE3F6E9);
  static const greenSurfaceFaint = Color(0xFFF2FBF5);
  static const greenHalo = Color(0xFFEEF7F0);
  static const border = Color(0xFFE3ECE6);
  static const borderSoft = Color(0xFFEEF2EF);
  static const borderMid = Color(0xFFD7E6DC);
  static const borderNeutral = Color(0xFFE6ECE8);
  static const trackNeutral = Color(0xFFEEF3EF);
  static const chipNeutral = Color(0xFFF1F4F2);
  static const pillNeutral = Color(0xFFEEF1F4);
  static const dividerNeutral = Color(0xFFECEFF2);

  // Bleus
  static const blue = Color(0xFF1F4E9C);
  static const blueMid = Color(0xFF2F6FD1);
  static const blueDeep = Color(0xFF2F5FC4);
  static const blueSurface = Color(0xFFE2EEFF);
  static const blueSurfaceSoft = Color(0xFFE4EDFF);
  static const blueNote = Color(0xFFEAF1FD);
  static const blueNoteAlt = Color(0xFFEAF0FA);
  static const blueNoteBorder = Color(0xFFC9D7EF);
  static const blueTag = Color(0xFF1D5FA8);
  static const steel = Color(0xFFA9B8C6);

  // Violets
  static const purple = Color(0xFF5B47C4);
  static const purpleDeep = Color(0xFF6B3FC4);
  static const purpleSurface = Color(0xFFEDE7FF);
  static const purpleSurfaceSoft = Color(0xFFF1E8FF);

  // Roses
  static const pink = Color(0xFFB4235A);
  static const pinkSurface = Color(0xFFFFE4EC);
  static const pinkSurfaceSoft = Color(0xFFFFE6EE);

  // Sarcelle
  static const teal = Color(0xFF0F766E);
  static const tealSurface = Color(0xFFDCF5F2);

  // États désactivés
  static const greenDisabled = Color(0xFF9BD6AC);
  static const neutralSurface = Color(0xFFEEF1F5);
  static const neutralBorder = Color(0xFFD5DBE5);
}

abstract final class VigieFonts {
  /// Police de toute l'application (Google Fonts, licence OFL), embarquée
  /// pour fonctionner hors connexion.
  static const app = 'Figtree';

  /// Chiffres du moniteur cardiaque.
  static const mono = 'JetBrainsMono';
  static const montserrat = 'Montserrat';
  static const inter = 'Inter';
  static const nunito = 'Nunito';
  static const jakarta = 'PlusJakartaSans';
}

/// Dégradé du bouton principal (`linear-gradient(180deg,#3FBF5C,#178A3A)`).
const vigieCtaGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [VigieColors.greenLight, VigieColors.greenMid],
);

/// Variante du bouton des étapes 1 et 2 (`#45C463 → #178A3A`).
const vigieCtaGradientBright = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [VigieColors.greenBright, VigieColors.greenMid],
);

const vigieYesGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [VigieColors.orangeLight, VigieColors.orangeDeep],
);

List<BoxShadow> vigieShadow(double y, double blur, Color color) => [
  BoxShadow(color: color, offset: Offset(0, y), blurRadius: blur),
];

/// Ombres récurrentes de la maquette.
abstract final class VigieShadows {
  static List<BoxShadow> card = vigieShadow(
    12,
    28,
    const Color(0x1213254B),
  ); // 0 12px 28px rgba(19,37,75,.07)
  static List<BoxShadow> softCard = vigieShadow(
    10,
    26,
    const Color(0x1213254B),
  );
  static List<BoxShadow> chip = vigieShadow(4, 14, const Color(0x1213254B));
  static List<BoxShadow> chipStrong = vigieShadow(
    6,
    16,
    const Color(0x1413254B),
  );
  static List<BoxShadow> cta = vigieShadow(8, 18, const Color(0x4D178A3A));
  static List<BoxShadow> ctaTall = vigieShadow(16, 30, const Color(0x59178A3A));
  static List<BoxShadow> ctaMid = vigieShadow(10, 22, const Color(0x4D178A3A));
  static List<BoxShadow> glass = vigieShadow(10, 24, const Color(0x1A13254B));
  static List<BoxShadow> nav = vigieShadow(12, 30, const Color(0x1F13254B));
  static List<BoxShadow> hero = vigieShadow(18, 40, const Color(0x1713254B));
  static List<BoxShadow> map = vigieShadow(20, 44, const Color(0x24178A3A));
  static List<BoxShadow> tile = vigieShadow(4, 12, const Color(0x0A13254B));
  static List<BoxShadow> tileOn = vigieShadow(10, 22, const Color(0x2E1F9D45));
  static List<BoxShadow> swipeCard = vigieShadow(
    14,
    30,
    const Color(0x1A13254B),
  );
  static List<BoxShadow> priority = vigieShadow(8, 22, const Color(0x24F39200));
  static List<BoxShadow> result = vigieShadow(8, 24, const Color(0x1413254B));
}

/// Fabrique de styles de texte : la maquette décrit chaque libellé par
/// famille / taille / graisse / couleur.
/// Fabrique des styles de la maquette.
///
/// `family` est conservé pour mémoire des planches, mais n'est plus appliqué :
/// toute l'application utilise la police du thème (Figtree).
TextStyle vigieText({
  required String family,
  required double size,
  required FontWeight weight,
  Color color = VigieColors.ink,
  double? height,
  double? letterSpacing,
  TextDecoration? decoration,
}) => TextStyle(
  fontFamily: VigieFonts.app,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
  letterSpacing: letterSpacing,
  decoration: decoration,
);
