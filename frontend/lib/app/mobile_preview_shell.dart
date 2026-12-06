import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// VIGIE CI est dessiné pour un téléphone : toutes les planches sont réglées
/// sur 390 points de large. Dans une fenêtre plus large (Chrome, macOS), le
/// contenu est donc présenté dans un cadre de la taille d'un téléphone,
/// centré, plutôt qu'étiré. Sur un vrai téléphone, ce cadre n'existe pas.
class MobilePreviewShell extends StatelessWidget {
  const MobilePreviewShell({required this.child, super.key});

  final Widget child;

  /// Largeur de conception des planches.
  static const phoneWidth = 390.0;

  /// Hauteur de la maquette de l'écran d'ouverture.
  static const phoneHeight = 845.0;

  /// Au-delà de cette largeur, la fenêtre n'est plus un téléphone.
  static const threshold = 480.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= threshold) return child;

    final height = math.min(
      phoneHeight,
      math.max(480.0, media.size.height - 40),
    );

    return ColoredBox(
      color: const Color(0xFFE6EBF0),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2613254B),
                blurRadius: 40,
                offset: Offset(0, 18),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: SizedBox(
              width: phoneWidth,
              height: height,
              child: MediaQuery(
                data: media.copyWith(
                  size: Size(phoneWidth, height),
                  padding: EdgeInsets.zero,
                  viewPadding: EdgeInsets.zero,
                  viewInsets: EdgeInsets.zero,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
