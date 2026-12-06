import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import 'vigilance_palette.dart';

/// Moniteur cardiaque : l'indice de vigilance, en grands chiffres lumineux.
///
/// L'indice vient du serveur. Le contrat ne le prévoit pas encore : tant
/// qu'il n'arrive pas, le moniteur affiche « — » au lieu d'un chiffre
/// inventé.
class VigilanceMonitor extends StatelessWidget {
  const VigilanceMonitor({required this.level, required this.index, super.key});

  final VigilanceLevel level;
  final int? index;

  @override
  Widget build(BuildContext context) {
    final palette = VigilancePalette.of(level);
    final value = index;
    final still = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: value == null
          ? 'Indice de vigilance non fourni, niveau ${palette.label.toLowerCase()}'
          : 'Indice de vigilance : $value pour cent, niveau '
                '${palette.label.toLowerCase()}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF0F1B2D),
            borderRadius: BorderRadius.circular(24),
            boxShadow: vigieShadow(10, 24, const Color(0x2613254B)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MiniHeart(color: palette.accent, beat: palette.beat),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'INDICE DE VIGILANCE',
                    style: vigieText(
                      family: VigieFonts.app,
                      size: 10.5,
                      weight: FontWeight.w700,
                      color: const Color(0xFF8FA3BF),
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (value == null)
                    _Digits(text: '—', color: palette.accent)
                  else if (still)
                    _Digits(text: '$value', color: palette.accent)
                  else
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: value.toDouble()),
                      duration: const Duration(milliseconds: 1000),
                      curve: Curves.easeOutCubic,
                      builder: (context, animated, _) => _Digits(
                        text: '${animated.round()}',
                        color: palette.accent,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Digits extends StatelessWidget {
  const _Digits({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(
        text,
        style: TextStyle(
          fontFamily: VigieFonts.mono,
          fontSize: 40,
          height: 1.05,
          fontWeight: FontWeight.w700,
          color: color,
          shadows: [
            Shadow(color: color.withValues(alpha: 0.55), blurRadius: 16),
          ],
        ),
      ),
      if (text != '—')
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 2),
          child: Text(
            '%',
            style: TextStyle(
              fontFamily: VigieFonts.mono,
              fontSize: 18,
              fontWeight: FontWeight.w400,
              color: color.withValues(alpha: 0.8),
            ),
          ),
        ),
    ],
  );
}

/// Petit cœur qui bat, à gauche des chiffres.
class _MiniHeart extends StatefulWidget {
  const _MiniHeart({required this.color, required this.beat});

  final Color color;
  final Duration beat;

  @override
  State<_MiniHeart> createState() => _MiniHeartState();
}

class _MiniHeartState extends State<_MiniHeart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.beat,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.scale(
        scale: still
            ? 1
            : 1 + 0.16 * (1 - Curves.easeOut.transform(_controller.value)),
        child: child,
      ),
      child: Icon(Icons.favorite, color: widget.color, size: 34),
    );
  }
}
