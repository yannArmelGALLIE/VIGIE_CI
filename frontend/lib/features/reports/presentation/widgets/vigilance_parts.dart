import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';

/// Noms de mois, pour la date affichée en haut de l'écran.
const vigilanceMonths = <String>[
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// Bouton rond d'action, avec son libellé en dessous.
class ActionCircle extends StatelessWidget {
  const ActionCircle({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 96,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: background,
                shape: BoxShape.circle,
                boxShadow: VigieShadows.chip,
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 24, color: foreground),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: vigieText(
                family: VigieFonts.app,
                size: 12,
                weight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Carte « Que faire maintenant », défilante à l'horizontale.
class AdviceCard extends StatelessWidget {
  const AdviceCard({
    required this.index,
    required this.title,
    required this.text,
    required this.accent,
    required this.border,
    super.key,
  });

  final int index;
  final String title;
  final String text;
  final Color accent;
  final Color border;

  @override
  // La maquette prévoit 118 × 132 ; les conduites à tenir imposées par le
  // cahier des charges y étaient tronquées, la carte est donc un peu plus
  // large et plus haute.
  Widget build(BuildContext context) => Container(
    width: 150,
    height: 152,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: border, width: 2.5),
      boxShadow: VigieShadows.chip,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          child: Text(
            '$index',
            style: vigieText(
              family: VigieFonts.app,
              size: 13,
              weight: FontWeight.w800,
              color: VigieColors.white,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: vigieText(
            family: VigieFonts.app,
            size: 13.5,
            weight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            style: vigieText(
              family: VigieFonts.app,
              size: 11.5,
              weight: FontWeight.w500,
              color: VigieColors.slate,
              height: 1.3,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Bandeau « Signalement envoyé », affiché à l'ouverture puis escamoté.
///
/// Il entre en glissant du haut, reste trois secondes, puis disparaît en
/// laissant le contenu remonter. Si le système demande de réduire les
/// animations, il s'affiche et s'efface sans mouvement.
class SentBanner extends StatefulWidget {
  const SentBanner({this.visible = const Duration(seconds: 3), super.key});

  final Duration visible;

  @override
  State<SentBanner> createState() => _SentBannerState();
}

class _SentBannerState extends State<SentBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 0,
  );
  Timer? _timer;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(widget.visible, () async {
      if (!mounted) return;
      await _controller.reverse();
      if (mounted) setState(() => _gone = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_gone) return const SizedBox.shrink();

    final still = MediaQuery.disableAnimationsOf(context);
    final curve = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

    return SizeTransition(
      sizeFactor: still ? const AlwaysStoppedAnimation(1) : curve,
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: still ? const AlwaysStoppedAnimation(1) : curve,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, -0.3),
            end: Offset.zero,
          ).animate(still ? const AlwaysStoppedAnimation(1) : curve),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Semantics(
              liveRegion: true,
              label: 'Signalement envoyé',
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: VigieColors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: VigieShadows.card,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE2F6E8),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        LucideIcons.check,
                        size: 20,
                        color: VigieColors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Signalement envoyé',
                            style: vigieText(
                              family: VigieFonts.app,
                              size: 15.5,
                              weight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Merci, vous aidez à protéger votre zone.',
                            style: vigieText(
                              family: VigieFonts.app,
                              size: 13,
                              weight: FontWeight.w500,
                              color: VigieColors.slate,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
