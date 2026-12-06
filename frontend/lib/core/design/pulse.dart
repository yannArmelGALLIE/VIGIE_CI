import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Tracé d'électrocardiogramme du logotype VIGIE CI.
///
/// La polyligne a été relevée point par point sur le logo, dans une boîte de
/// référence de 63,5 × 46. Elle est redimensionnée pour accompagner le texte,
/// quelle que soit la taille du mot-logo.
class VigiePulse extends StatelessWidget {
  const VigiePulse({
    required this.height,
    this.color = VigieColors.pulseGreen,
    super.key,
  });

  /// Hauteur du tracé ; la largeur en découle.
  final double height;
  final Color color;

  static const boxWidth = 63.5;
  static const boxHeight = 46.0;

  /// Épaisseur relevée sur le logo, rapportée à la boîte de référence.
  static const _strokeWidth = 2.4;

  static const points = <Offset>[
    Offset(0, 25.5),
    Offset(9, 25.3),
    Offset(12, 22.3),
    Offset(15, 26.3),
    Offset(18, 30.5),
    Offset(24.5, 1),
    Offset(26.5, 45.9),
    Offset(31.5, 26.5),
    Offset(34.5, 30.3),
    Offset(40.5, 22.7),
    Offset(45, 25.5),
    Offset(63.5, 25.5),
  ];

  @override
  Widget build(BuildContext context) {
    final scale = height / boxHeight;
    return CustomPaint(
      size: Size(boxWidth * scale, height),
      painter: VigiePulsePainter(scale: scale, color: color),
    );
  }
}

class VigiePulsePainter extends CustomPainter {
  const VigiePulsePainter({required this.scale, required this.color});

  final double scale;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(
        VigiePulse.points.first.dx * scale,
        VigiePulse.points.first.dy * scale,
      );
    for (final point in VigiePulse.points.skip(1)) {
      path.lineTo(point.dx * scale, point.dy * scale);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = VigiePulse._strokeWidth * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant VigiePulsePainter oldDelegate) =>
      oldDelegate.scale != scale || oldDelegate.color != color;
}
