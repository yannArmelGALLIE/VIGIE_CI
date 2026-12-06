import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/pulse.dart';
import '../../../core/design/tokens.dart';
import '../../../core/router/app_router.dart';

/// Écran d'ouverture, reproduit d'après la maquette fournie (390 × 845).
///
/// Toutes les constantes de ce fichier sont des mesures relevées sur cette
/// image : positions en points pour un écran de 390 de large, couleurs
/// prélevées au pixel. La mise en page est ancrée en haut pour l'en-tête et
/// l'illustration, en bas pour le bloc d'action et le pied de page ; sur un
/// écran plus haut que la maquette, l'espace supplémentaire s'ouvre donc
/// entre l'illustration et le sous-titre.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const designWidth = 390.0;
  static const designHeight = 845.0;

  // Couleurs relevées sur la maquette.
  static const green = Color(0xFF0F7631);
  static const orange = Color(0xFFFE9004);
  static const navy = Color(0xFF102757);
  static const greenBright = Color(0xFF109635);
  static const pulseGreen = Color(0xFF1B9D3F);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: LayoutBuilder(
      builder: (context, constraints) {
        // L'écran est dessiné en positions absolues sur une planche de
        // 390 × 845. On s'adapte donc à la dimension la plus contraignante :
        // sur un écran plus court — le navigateur d'un téléphone, qui garde
        // ses barres — se caler sur la largeur ferait déborder la planche et
        // le texte passerait sur l'illustration.
        final s = math.min(
          constraints.maxWidth / designWidth,
          constraints.maxHeight / designHeight,
        );

        return Center(
          child: SizedBox(
            width: designWidth * s,
            height: designHeight * s,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _SplashBackground(s)),
                // En-tête : logotype et slogan, sans aucune identité officielle.
                Positioned(top: 62 * s, left: 0, right: 0, child: _Wordmark(s)),
                Positioned(
                  top: 118 * s,
                  left: 0,
                  right: 0,
                  child: Text(
                    'Surveillons. Alertons. Protégeons.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: VigieFonts.app,
                      fontSize: 11.5 * s,
                      height: 1.0,
                      fontWeight: FontWeight.w700,
                      color: navy,
                    ),
                  ),
                ),
                // Illustration : la soignante dans la carte de Côte d'Ivoire.
                Positioned(
                  top: 193.6 * s,
                  left: 20 * s,
                  width: 364 * s,
                  child: Image.asset(
                    'assets/images/hero_vigie_ci.png',
                    fit: BoxFit.fitWidth,
                    semanticLabel:
                        'Une soignante consulte VIGIE CI sur son téléphone, dans '
                        'un village de Côte d’Ivoire',
                  ),
                ),
                // Bloc d'action, ancré en bas.
                Positioned(
                  bottom: 204.6 * s,
                  left: 0,
                  right: 0,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text:
                              'Plateforme intelligente\n'
                              'de surveillance sanitaire\n',
                        ),
                        TextSpan(
                          text: 'et d’alerte précoce',
                          style: TextStyle(color: greenBright),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: VigieFonts.app,
                      fontSize: 19.7 * s,
                      height: 1.16,
                      fontWeight: FontWeight.w700,
                      color: navy,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 126.3 * s,
                  left: 24.5 * s,
                  right: 24.5 * s,
                  child: _StartButton(
                    scale: s,
                    onPressed: () => context.go(AppRoutes.selectSpace),
                  ),
                ),
                Positioned(
                  bottom: 95.7 * s,
                  left: 0,
                  right: 0,
                  child: _Dots(s),
                ),
                Positioned(
                  bottom: 50.8 * s,
                  left: 24.3 * s,
                  right: 24.3 * s,
                  child: _Footer(s),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// « VIGIE CI » centré, le tracé d'électrocardiogramme débordant à droite.
class _Wordmark extends StatelessWidget {
  const _Wordmark(this.scale);

  final double scale;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 60 * scale,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 297.5 * scale,
          top: 9.2 * scale,
          child: CustomPaint(
            size: Size(
              VigiePulse.boxWidth * scale,
              VigiePulse.boxHeight * scale,
            ),
            painter: VigiePulsePainter(
              scale: scale,
              color: WelcomeScreen.pulseGreen,
            ),
          ),
        ),
        Center(
          child: Text.rich(
            const TextSpan(
              children: [
                TextSpan(text: 'VIGIE'),
                TextSpan(
                  text: ' CI',
                  style: TextStyle(color: WelcomeScreen.orange),
                ),
              ],
            ),
            // Le logotype garde la typographie de la marque.
            style: TextStyle(
              fontFamily: VigieFonts.montserrat,
              fontSize: 52.5 * scale,
              height: 1.0,
              fontWeight: FontWeight.w800,
              letterSpacing: -2.4 * scale,
              color: WelcomeScreen.green,
            ),
          ),
        ),
      ],
    ),
  );
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.scale, required this.onPressed});

  final double scale;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Commencer',
    child: GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 61.8 * scale,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30.9 * scale),
          gradient: const LinearGradient(
            begin: Alignment(0.55, -1),
            end: Alignment(-0.2, 1),
            colors: [Color(0xFF57B544), Color(0xFF2EAE56), Color(0xFF127B32)],
            stops: [0, 0.3, 1],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0x3A1E9B3F),
              blurRadius: 24 * scale,
              offset: Offset(0, 10 * scale),
            ),
          ],
        ),
        child: Stack(
          children: [
            Center(
              child: Text(
                'Commencer',
                style: TextStyle(
                  fontFamily: VigieFonts.app,
                  fontSize: 20.7 * scale,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            Positioned(
              right: 26.5 * scale,
              top: 0,
              bottom: 0,
              child: Center(
                child: CustomPaint(
                  size: Size(21.5 * scale, 19 * scale),
                  painter: _ArrowPainter(scale),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.scale);

  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    final y = size.height / 2;
    canvas
      ..drawLine(Offset(0, y), Offset(size.width, y), paint)
      ..drawPath(
        Path()
          ..moveTo(size.width - size.height * 0.45, y - size.height * 0.45)
          ..lineTo(size.width, y)
          ..lineTo(size.width - size.height * 0.45, y + size.height * 0.45),
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter oldDelegate) =>
      oldDelegate.scale != scale;
}

class _Dots extends StatelessWidget {
  const _Dots(this.scale);

  final double scale;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var index = 0; index < 3; index++) ...[
        if (index > 0) SizedBox(width: 16.3 * scale),
        Container(
          width: 9.6 * scale,
          height: 9.6 * scale,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: index == 0
                ? const Color(0xFF149A33)
                : const Color(0xFFDFDEDE),
          ),
        ),
      ],
    ],
  );
}

class _Footer extends StatelessWidget {
  const _Footer(this.scale);

  final double scale;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(top: 4.5 * scale),
          child: Container(height: 1 * scale, color: const Color(0xFFEDEDED)),
        ),
      ),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 9 * scale),
        child: Text(
          'Surveillance sanitaire communautaire',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: VigieFonts.app,
            fontSize: 11 * scale,
            height: 1.32,
            fontWeight: FontWeight.w700,
            color: WelcomeScreen.navy,
          ),
        ),
      ),
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(top: 4.5 * scale),
          child: Container(height: 1 * scale, color: const Color(0xFFEDEDED)),
        ),
      ),
    ],
  );
}

/// Fond : les deux voiles verts très clairs du haut et les vagues aux
/// couleurs nationales en bas, relevés sur la maquette.
class _SplashBackground extends CustomPainter {
  const _SplashBackground(this.scale);

  final double scale;

  static const _wash = Color(0xFFF0F8F2);
  static const _greenBright = Color(0xFF1FBE3B);
  static const _greenDark = Color(0xFF168C32);
  static const _orangeBright = Color(0xFFFE9005);
  static const _orangeDark = Color(0xFFDC7D0E);

  // Sommets des vagues, relevés tous les ~18 points sur la maquette.
  static const _greenBrightTop = <Offset>[
    Offset(0, 780),
    Offset(18, 790),
    Offset(37, 800),
    Offset(55, 807.5),
    Offset(73, 814),
    Offset(91, 820),
    Offset(110, 825),
    Offset(128, 828.5),
    Offset(147, 831),
    Offset(165, 833),
    Offset(183, 834.5),
    Offset(196, 845),
  ];
  static const _greenDarkTop = <Offset>[
    Offset(0, 800),
    Offset(20, 812),
    Offset(50, 821),
    Offset(90, 836),
    Offset(130, 845),
  ];
  static const _orangeBrightTop = <Offset>[
    Offset(390, 796),
    Offset(366, 798),
    Offset(348, 801.5),
    Offset(330, 805),
    Offset(311, 809),
    Offset(293, 814),
    Offset(275, 819),
    Offset(256, 824),
    Offset(238, 830),
    Offset(220, 835),
    Offset(201, 841),
    Offset(201, 845),
  ];
  static const _orangeDarkTop = <Offset>[
    Offset(390, 822),
    Offset(355, 826),
    Offset(320, 829),
    Offset(285, 834),
    Offset(255, 841),
    Offset(242, 845),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = size.height;

    // Voiles du haut (ancrés en haut).
    final left = Path()
      ..moveTo(0, 61.8 * scale)
      ..quadraticBezierTo(42 * scale, 118 * scale, 72 * scale, 200 * scale)
      ..lineTo(0, 201 * scale)
      ..close();
    final right = Path()
      ..moveTo(size.width, 45.8 * scale)
      ..quadraticBezierTo(300 * scale, 98 * scale, 232 * scale, 196 * scale)
      ..quadraticBezierTo(322 * scale, 152 * scale, size.width, 136.9 * scale)
      ..close();
    final wash = Paint()..color = _wash;
    canvas
      ..drawPath(left, wash)
      ..drawPath(right, wash);

    // Le voile qui entoure l'illustration : il va d'un bord à l'autre sur la
    // maquette, l'image ne porte donc aucun liseré.
    final band = Rect.fromLTWH(0, 193.6 * scale, size.width, 362 * scale);
    canvas.drawRect(
      band,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFEDF5EF), Color(0xFFF4F9FB), Color(0xFFDFEFFB)],
          stops: [0, 0.55, 1],
        ).createShader(band),
    );
    // Ses deux bords s'éteignent dans le blanc : le voile n'a pas d'arête.
    // Ces fondus restent sous l'illustration, qui est peinte par-dessus.
    void fade(Rect rect, List<Color> colors) => canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect),
    );
    const transparent = Color(0x00FFFFFF);
    fade(Rect.fromLTWH(0, band.top, size.width, 26 * scale), const [
      Colors.white,
      transparent,
    ]);
    fade(
      Rect.fromLTWH(0, band.bottom - 58 * scale, size.width, 58 * scale),
      const [transparent, Colors.white],
    );

    // Vagues du bas (ancrées en bas).
    void wave(List<Offset> top, Color color, {required bool fromLeft}) {
      final path = Path()
        ..moveTo(top.first.dx * scale, bottom - (845 - top.first.dy) * scale);
      for (final point in top.skip(1)) {
        path.lineTo(point.dx * scale, bottom - (845 - point.dy) * scale);
      }
      path
        ..lineTo(fromLeft ? 0 : size.width, bottom)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    wave(_greenBrightTop, _greenBright, fromLeft: true);
    wave(_greenDarkTop, _greenDark, fromLeft: true);
    wave(_orangeBrightTop, _orangeBright, fromLeft: false);
    wave(_orangeDarkTop, _orangeDark, fromLeft: false);
  }

  @override
  bool shouldRepaint(covariant _SplashBackground oldDelegate) =>
      oldDelegate.scale != scale;
}
