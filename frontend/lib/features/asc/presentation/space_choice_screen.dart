import 'package:material_ui/material_ui.dart';

import '../../../core/design/stroke_icon.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/router/app_router.dart';

/// Choix de l'espace, juste après l'écran d'ouverture.
///
/// Les deux cartes se comportent comme des boutons radio ; un seul bouton,
/// en bas, mène à l'espace retenu. Le citoyen entre sans compte.
class SpaceChoiceScreen extends StatefulWidget {
  const SpaceChoiceScreen({super.key});

  @override
  State<SpaceChoiceScreen> createState() => _SpaceChoiceScreenState();
}

enum _Space { citizen, asc }

class _SpaceChoiceScreenState extends State<SpaceChoiceScreen> {
  _Space _selected = _Space.citizen;

  static const _green = Color(0xFF2F9E44);
  static const _blue = Color(0xFF2F5FC4);

  @override
  Widget build(BuildContext context) {
    final citizen = _selected == _Space.citizen;
    final still = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF1F8F3), Color(0xFFFBF7F2)],
          ),
        ),
        child: Stack(
          children: [
            // Halos très doux, vert en haut à gauche, orange en bas à droite.
            const Positioned(
              top: -120,
              left: -90,
              child: _Halo(color: Color(0x3341C06A), size: 300),
            ),
            const Positioned(
              bottom: -130,
              right: -80,
              child: _Halo(color: Color(0x2EF39200), size: 320),
            ),
            SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 34, 20, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Center(child: VigieWordmark(fontSize: 34)),
                          const SizedBox(height: 30),
                          Text(
                            'Bienvenue sur VIGIE CI',
                            style: vigieText(
                              family: VigieFonts.app,
                              size: 29,
                              weight: FontWeight.w800,
                              color: const Color(0xFF13254B),
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Qui êtes-vous ? Choisissez votre espace pour '
                            'continuer.',
                            style: vigieText(
                              family: VigieFonts.app,
                              size: 16,
                              weight: FontWeight.w500,
                              color: const Color(0xFF4B5563),
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 24),
                          _SpaceOption(
                            image: 'assets/images/espace_citoyen.jpg',
                            avatarBackground: const Color(0xFFCFF0D9),
                            title: 'Espace citoyen',
                            description:
                                'Signalez une situation, recevez les alertes '
                                'et les conseils de votre zone.',
                            chips: const ['Sans compte', 'Anonyme'],
                            chipBackground: const Color(0xFFE7F5EA),
                            chipInk: const Color(0xFF237A34),
                            accent: _green,
                            tint: const Color(0xFFF3FBF5),
                            selected: citizen,
                            still: still,
                            onTap: () =>
                                setState(() => _selected = _Space.citizen),
                          ),
                          const SizedBox(height: 14),
                          _SpaceOption(
                            image: 'assets/images/espace_asc.jpg',
                            avatarBackground: const Color(0xFFFFE3C7),
                            title: 'Agent de santé communautaire',
                            description:
                                'Collectez et transmettez les signalements '
                                'de votre zone.',
                            chips: const ['Compte requis', 'Professionnel'],
                            chipBackground: const Color(0xFFE4EDFF),
                            chipInk: const Color(0xFF1F4E9C),
                            accent: _blue,
                            tint: const Color(0xFFF4F8FF),
                            selected: !citizen,
                            still: still,
                            onTap: () => setState(() => _selected = _Space.asc),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                    child: _Continue(
                      label: citizen
                          ? 'Continuer comme citoyen'
                          : 'Se connecter',
                      gradient: citizen
                          ? const [Color(0xFF4DB862), Color(0xFF2A8C3D)]
                          : const [Color(0xFF4F84E8), Color(0xFF2F5FC4)],
                      still: still,
                      onPressed: () => citizen
                          ? AppRoutes.goLocality(context)
                          : AppRoutes.goAscLogin(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Halo extends StatelessWidget {
  const _Halo({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0, 0.72],
        ),
      ),
    ),
  );
}

/// Une carte du groupe : avatar, texte, étiquettes et rond à cocher.
class _SpaceOption extends StatelessWidget {
  const _SpaceOption({
    required this.image,
    required this.avatarBackground,
    required this.title,
    required this.description,
    required this.chips,
    required this.chipBackground,
    required this.chipInk,
    required this.accent,
    required this.tint,
    required this.selected,
    required this.still,
    required this.onTap,
  });

  final String image;
  final Color avatarBackground;
  final String title;
  final String description;
  final List<String> chips;
  final Color chipBackground;
  final Color chipInk;
  final Color accent;
  final Color tint;
  final bool selected;
  final bool still;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    selected: selected,
    button: true,
    label: '$title. $description',
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: still ? Duration.zero : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selected ? tint : VigieColors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: selected ? accent : const Color(0x00000000),
            width: 2.5,
          ),
          boxShadow: selected
              ? vigieShadow(12, 26, accent.withValues(alpha: 0.22))
              : VigieShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: avatarBackground,
                    shape: BoxShape.circle,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(image, fit: BoxFit.cover),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 19,
                          weight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 14,
                          weight: FontWeight.w500,
                          color: VigieColors.slate,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _Radio(selected: selected, accent: accent, still: still),
              ],
            ),
            const SizedBox(height: 12),
            // Toute la largeur de la carte : les deux étiquettes tiennent
            // ainsi côte à côte.
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final chip in chips)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: chipBackground,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      chip,
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 12,
                        weight: FontWeight.w600,
                        color: chipInk,
                      ),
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

class _Radio extends StatelessWidget {
  const _Radio({
    required this.selected,
    required this.accent,
    required this.still,
  });

  final bool selected;
  final Color accent;
  final bool still;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: still ? Duration.zero : const Duration(milliseconds: 200),
    width: 26,
    height: 26,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: selected ? accent : Colors.transparent,
      border: Border.all(
        color: selected ? accent : VigieColors.borderMid,
        width: 2,
      ),
    ),
    child: selected
        ? Center(
            child: Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          )
        : null,
  );
}

class _Continue extends StatelessWidget {
  const _Continue({
    required this.label,
    required this.gradient,
    required this.still,
    required this.onPressed,
  });

  final String label;
  final List<Color> gradient;
  final bool still;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: still ? Duration.zero : const Duration(milliseconds: 200),
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gradient,
          ),
          borderRadius: BorderRadius.circular(999),
          boxShadow: vigieShadow(10, 22, gradient.last.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: vigieText(
                  family: VigieFonts.app,
                  size: 17,
                  weight: FontWeight.w700,
                  color: VigieColors.white,
                ),
              ),
            ),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: VigieColors.white.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const StrokeIcon(
                VigiePaths.arrowRight,
                size: 17,
                color: VigieColors.white,
                strokeWidth: 2.4,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
