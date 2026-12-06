import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import 'vigilance_palette.dart';

/// Scène de l'écran de vigilance : un cœur qui bat à la cadence du niveau,
/// son halo, un tracé d'électrocardiogramme qui défile derrière, et la
/// pastille de rythme.
///
/// Tout est dessiné dans l'application. La scène se fige quand le système
/// demande de réduire les animations.
class VigilanceScene extends StatefulWidget {
  const VigilanceScene({required this.level, this.height = 214, super.key});

  final VigilanceLevel level;
  final double height;

  @override
  State<VigilanceScene> createState() => _VigilanceSceneState();
}

class _VigilanceSceneState extends State<VigilanceScene>
    with TickerProviderStateMixin {
  late final AnimationController _beat = AnimationController(
    vsync: this,
    duration: VigilancePalette.of(widget.level).beat,
  );
  late final AnimationController _trace = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didUpdateWidget(VigilanceScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.level != widget.level) {
      _beat.duration = VigilancePalette.of(widget.level).beat;
      if (_beat.isAnimating) _beat.repeat();
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    _trace.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    for (final controller in [_beat, _trace]) {
      if (still) {
        controller.stop();
      } else if (!controller.isAnimating) {
        controller.repeat();
      }
    }

    final palette = VigilancePalette.of(widget.level);

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        children: [
          // Le tracé et le halo débordent du cadre : on les y enferme.
          Positioned.fill(
            child: ClipRect(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_beat, _trace]),
                  builder: (context, _) => CustomPaint(
                    painter: _HeartScenePainter(
                      accent: palette.accent,
                      beat: still ? 0.0 : _beat.value,
                      trace: still ? 0.0 : _trace.value,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 14,
            top: 14,
            child: _RhythmPill(
              label: palette.rhythm,
              accent: palette.accent,
              beat: _beat,
              still: still,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pastille blanche avec un point qui clignote à chaque battement.
class _RhythmPill extends StatelessWidget {
  const _RhythmPill({
    required this.label,
    required this.accent,
    required this.beat,
    required this.still,
  });

  final String label;
  final Color accent;
  final Animation<double> beat;
  final bool still;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(999),
      boxShadow: VigieShadows.chip,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: beat,
          builder: (context, _) => Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(
                alpha: still ? 1 : 0.35 + 0.65 * (1 - beat.value),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: vigieText(
            family: VigieFonts.app,
            size: 12.5,
            weight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _HeartScenePainter extends CustomPainter {
  const _HeartScenePainter({
    required this.accent,
    required this.beat,
    required this.trace,
  });

  final Color accent;

  /// Avancement du battement, de 0 à 1.
  final double beat;

  /// Défilement du tracé, de 0 à 1.
  final double trace;

  /// Deux secousses par cycle, comme un vrai battement.
  double get _pulse {
    final first = math.exp(-math.pow(beat * 10 - 0.6, 2).toDouble());
    final second = 0.55 * math.exp(-math.pow(beat * 10 - 2.1, 2).toDouble());
    return first + second;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.52);
    final scale = 1 + _pulse * 0.08;
    final heartHeight = size.height * 0.52 * scale;

    _paintEcg(canvas, size, center);

    // Halo qui pulse.
    for (final ring in [1.55, 1.25]) {
      canvas.drawCircle(
        center,
        heartHeight * ring * 0.5,
        Paint()..color = accent.withValues(alpha: 0.07 + 0.05 * _pulse),
      );
    }

    _paintHeart(canvas, center, heartHeight);
  }

  void _paintEcg(Canvas canvas, Size size, Offset center) {
    final baseline = center.dy + size.height * 0.1;
    final path = Path();
    final width = size.width;
    final shift = trace * width * 0.5;
    for (var x = -width * 0.5; x <= width * 1.5; x += 2) {
      final local = ((x + shift) % (width * 0.5)) / (width * 0.5);
      final y = baseline - _ecgAt(local) * size.height * 0.18;
      if (x <= -width * 0.5) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = accent.withValues(alpha: 0.28),
    );
  }

  /// Un cycle d'électrocardiogramme, de 0 à 1.
  double _ecgAt(double t) {
    if (t < 0.34) return 0;
    if (t < 0.38) return (t - 0.34) / 0.04 * 0.12;
    if (t < 0.42) return 0.12 - (t - 0.38) / 0.04 * 0.12;
    if (t < 0.46) return -(t - 0.42) / 0.04 * 0.2;
    if (t < 0.52) return -0.2 + (t - 0.46) / 0.06 * 1.2;
    if (t < 0.58) return 1 - (t - 0.52) / 0.06 * 1.35;
    if (t < 0.64) return -0.35 + (t - 0.58) / 0.06 * 0.35;
    if (t < 0.78) return math.sin((t - 0.64) / 0.14 * math.pi) * 0.18;
    return 0;
  }

  void _paintHeart(Canvas canvas, Offset center, double height) {
    final width = height * 1.06;
    final rect = Rect.fromCenter(center: center, width: width, height: height);
    final heart = _heartPath(rect);

    canvas
      ..drawPath(
        heart,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(accent, Colors.white, 0.28)!,
              accent,
              Color.lerp(accent, Colors.black, 0.18)!,
            ],
          ).createShader(rect),
      )
      // Veines claires.
      ..save()
      ..clipPath(heart);
    final vein = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = height * 0.022
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.35);
    canvas
      ..drawPath(
        Path()
          ..moveTo(rect.center.dx - width * 0.02, rect.top + height * 0.3)
          ..quadraticBezierTo(
            rect.center.dx - width * 0.16,
            rect.center.dy,
            rect.center.dx - width * 0.06,
            rect.bottom - height * 0.14,
          ),
        vein,
      )
      ..drawPath(
        Path()
          ..moveTo(rect.center.dx + width * 0.08, rect.top + height * 0.36)
          ..quadraticBezierTo(
            rect.center.dx + width * 0.2,
            rect.center.dy + height * 0.1,
            rect.center.dx + width * 0.04,
            rect.bottom - height * 0.2,
          ),
        vein,
      )
      ..restore();

    // Vaisseaux sur le dessus.
    final vessel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = height * 0.055
      ..strokeCap = StrokeCap.round
      ..color = Color.lerp(accent, Colors.black, 0.12)!;
    canvas
      ..drawPath(
        Path()
          ..moveTo(rect.center.dx - width * 0.1, rect.top + height * 0.08)
          ..quadraticBezierTo(
            rect.center.dx - width * 0.2,
            rect.top - height * 0.14,
            rect.center.dx - width * 0.3,
            rect.top - height * 0.05,
          ),
        vessel,
      )
      ..drawPath(
        Path()
          ..moveTo(rect.center.dx + width * 0.06, rect.top + height * 0.06)
          ..quadraticBezierTo(
            rect.center.dx + width * 0.16,
            rect.top - height * 0.18,
            rect.center.dx + width * 0.26,
            rect.top - height * 0.02,
          ),
        vessel,
      )
      // Reflet.
      ..drawOval(
        Rect.fromCenter(
          center: Offset(
            rect.center.dx - width * 0.18,
            rect.top + height * 0.3,
          ),
          width: width * 0.18,
          height: height * 0.12,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
  }

  Path _heartPath(Rect r) {
    final path = Path()..moveTo(r.center.dx, r.bottom);
    path
      ..cubicTo(
        r.left - r.width * 0.04,
        r.center.dy + r.height * 0.08,
        r.left + r.width * 0.02,
        r.top - r.height * 0.06,
        r.center.dx - r.width * 0.02,
        r.top + r.height * 0.22,
      )
      ..cubicTo(
        r.right - r.width * 0.02,
        r.top - r.height * 0.06,
        r.right + r.width * 0.04,
        r.center.dy + r.height * 0.08,
        r.center.dx,
        r.bottom,
      )
      ..close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _HeartScenePainter oldDelegate) =>
      oldDelegate.beat != beat ||
      oldDelegate.trace != trace ||
      oldDelegate.accent != accent;
}
