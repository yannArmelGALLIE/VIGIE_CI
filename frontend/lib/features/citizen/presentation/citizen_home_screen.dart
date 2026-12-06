import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/figures.dart';
import '../../../core/design/stroke_icon.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/router/app_router.dart';
import '../../prevention/application/zone_messages.dart';
import '../application/citizen_session.dart';
import '../data/locality.dart';
import 'widgets/ci_map.dart';

/// Planche 2 — « Accueil ».
class CitizenHomeScreen extends ConsumerWidget {
  const CitizenHomeScreen({super.key});

  static const _sidePadding = EdgeInsets.symmetric(horizontal: 20);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locality = ref.watch(selectedLocalityProvider);
    if (locality == null) return const SizedBox.shrink();

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF6EE), Color(0xFFF4FAF6), Color(0xFFF7F8FC)],
            stops: [0, 0.22, 1],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -140,
              right: -120,
              child: _Halo(size: 380, color: const Color(0x59FFC48C)),
            ),
            Positioned(
              top: 60,
              left: -160,
              child: _Halo(size: 380, color: const Color(0x2E3FBF5C)),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _Header(locality: locality),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(top: 10, bottom: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: _sidePadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bonjour',
                                  style: vigieText(
                                    family: VigieFonts.montserrat,
                                    size: 28,
                                    weight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Prenons soin de votre quartier, ensemble.',
                                  style: vigieText(
                                    family: VigieFonts.inter,
                                    size: 15,
                                    weight: FontWeight.w500,
                                    color: VigieColors.slateAlt,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16),
                            child: CiMapSection(),
                          ),
                          const SizedBox(height: 24),
                          Padding(
                            padding: _sidePadding,
                            child: _QuickActions(
                              onReport: () => AppRoutes.goReport(context),
                              onPrevention: () =>
                                  AppRoutes.goPrevention(context),
                              onMap: () => AppRoutes.goMap(context),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Padding(
                            padding: _sidePadding,
                            child: _ReportCallToAction(
                              onReport: () => AppRoutes.goReport(context),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _PreventionCarousel(
                            onOpen: () => AppRoutes.goPrevention(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                  VigieHomeNav(
                    onHome: () {},
                    onAssistant: () => AppRoutes.goAssistant(context),
                    alerts: ref.watch(unreadCountProvider),
                    onReport: () => AppRoutes.goReport(context),
                    onAlerts: () => AppRoutes.goPrevention(context),
                    onProfile: () => AppRoutes.goSettings(context),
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
  const _Halo({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0, 0.7],
        ),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.locality});

  final Locality locality;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, left: 20, right: 20, bottom: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Le logotype porte le tracé cardiaque ; il se réduit plutôt que de
        // déborder quand le nom de la localité est long.
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: VigieWordmark(fontSize: 21),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            Semantics(
              button: true,
              label: 'Changer de localité, actuellement ${locality.name}',
              child: GestureDetector(
                onTap: () => AppRoutes.goLocality(context),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.only(left: 9, right: 11),
                  decoration: BoxDecoration(
                    color: VigieColors.white,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: VigieShadows.chip,
                  ),
                  child: Row(
                    children: [
                      const StrokeIcon(
                        VigiePaths.mapPin,
                        size: 16,
                        color: VigieColors.orange,
                        strokeWidth: 2.2,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        locality.name,
                        style: vigieText(
                          family: VigieFonts.inter,
                          size: 13,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const StrokeIcon(
                        VigiePaths.chevronDown,
                        size: 14,
                        color: VigieColors.slateAlt,
                        strokeWidth: 2.2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            VigieRoundButton(
              paths: VigiePaths.bell,
              semanticLabel: 'Notifications',
              size: 44,
              iconSize: 20,
              strokeWidth: 2,
              shadow: VigieShadows.chip,
              onPressed: () => AppRoutes.goPrevention(context),
            ),
          ],
        ),
      ],
    ),
  );
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onReport,
    required this.onPrevention,
    required this.onMap,
  });

  final VoidCallback onReport;
  final VoidCallback onPrevention;
  final VoidCallback onMap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Actions rapides',
    child: Row(
      children: [
        _QuickAction(
          asset: 'quick_report',
          label: 'Signaler',
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFDDF5E5),
            Color(0xFFBDEBCB),
          ],
          onTap: onReport,
        ),
        const SizedBox(width: 8),
        _QuickAction(
          asset: 'quick_map',
          label: 'Carte',
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFE1EEFF),
            Color(0xFFC4DCFF),
          ],
          onTap: onMap,
        ),
        const SizedBox(width: 8),
        _QuickAction(
          asset: 'quick_alerts',
          label: 'Alertes',
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFFFF1D6),
            Color(0xFFFFE0A6),
          ],
          onTap: onPrevention,
        ),
        const SizedBox(width: 8),
        _QuickAction(
          asset: 'quick_prevention',
          label: 'Prévention',
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFDCF5F2),
            Color(0xFFB9EBE5),
          ],
          onTap: onPrevention,
        ),
      ],
    ),
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.asset,
    required this.label,
    required this.colors,
    required this.onTap,
  });

  final String asset;
  final String label;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.4, -0.5),
                  colors: colors,
                  stops: const [0, 0.45, 1],
                ),
                boxShadow: vigieShadow(10, 20, const Color(0x1413254B)),
              ),
              alignment: Alignment.center,
              child: VigieFigure.asset(asset, width: 34, height: 34),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: vigieText(
                family: VigieFonts.inter,
                size: 12.5,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReportCallToAction extends StatelessWidget {
  const _ReportCallToAction({required this.onReport});

  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(32),
      boxShadow: VigieShadows.hero,
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 350 / 200,
          child: Image.asset(
            'assets/images/illu_signalement.jpg',
            fit: BoxFit.cover,
            semanticLabel:
                'Une habitante signale un cas depuis son téléphone, devant '
                'sa maison',
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: VigieColors.greenSurfaceSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const StrokeIcon(
                      VigiePaths.lockBadge,
                      size: 12,
                      color: VigieColors.green,
                      strokeWidth: 2.4,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Anonyme · sans compte',
                      style: vigieText(
                        family: VigieFonts.inter,
                        size: 11,
                        weight: FontWeight.w700,
                        color: VigieColors.green,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Signaler un cas',
                style: vigieText(
                  family: VigieFonts.montserrat,
                  size: 23,
                  weight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Pour vous ou un proche, depuis chez vous. '
                'Moins d\'une minute.',
                style: vigieText(
                  family: VigieFonts.inter,
                  size: 14,
                  weight: FontWeight.w500,
                  color: VigieColors.slate,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              VigieCta(
                label: 'Signaler maintenant',
                onPressed: onReport,
                height: 56,
                fontSize: 17,
                gap: 10,
                shadow: VigieShadows.ctaMid,
                trailing: const StrokeIcon(
                  VigiePaths.arrowRight,
                  size: 20,
                  color: VigieColors.white,
                  strokeWidth: 2.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PreventionCarousel extends StatelessWidget {
  const _PreventionCarousel({required this.onOpen});

  final VoidCallback onOpen;

  static const _cards = <_PreventionCardData>[
    _PreventionCardData(
      asset: 'card_hygiene',
      image: 'assets/images/illu_mains.jpg',
      tag: 'Hygiène',
      tagColor: VigieColors.blueTag,
      title: 'Lavez-vous les mains',
      text: 'Au savon, avant de manger et après les toilettes.',
      from: Color(0xFFD6EEFF),
      to: Color(0xFFEEF8FF),
    ),
    _PreventionCardData(
      asset: 'card_water',
      image: 'assets/images/illu_eau.jpg',
      tag: 'Eau',
      tagColor: VigieColors.green,
      title: 'Buvez une eau sûre',
      text: 'Eau traitée ou bouillie, gardée dans un récipient fermé.',
      from: Color(0xFFD2F4E0),
      to: Color(0xFFEEFBF3),
    ),
    _PreventionCardData(
      asset: 'card_vaccine',
      disc: 'assets/images/illu_vaccin.jpg',
      tag: 'Vaccination',
      tagColor: Color(0xFFA84A0E),
      title: 'Faites-vous vacciner',
      text: 'Suivez le calendrier vaccinal de votre famille.',
      from: Color(0xFFFFE2D2),
      to: Color(0xFFFFF3EC),
    ),
    _PreventionCardData(
      asset: 'card_mosquito',
      disc: 'assets/images/illu_moustiquaire.jpg',
      tag: 'Paludisme',
      tagColor: VigieColors.purple,
      title: 'Dormez sous moustiquaire',
      text: 'Chaque nuit, pour toute la famille.',
      from: Color(0xFFE6DEFF),
      to: Color(0xFFF5F2FF),
    ),
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Prenez soin de vous',
              style: vigieText(
                family: VigieFonts.montserrat,
                size: 19,
                weight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            Semantics(
              button: true,
              child: GestureDetector(
                onTap: onOpen,
                behavior: HitTestBehavior.opaque,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Center(
                    child: Text(
                      'Tout voir',
                      style: vigieText(
                        family: VigieFonts.inter,
                        size: 13,
                        weight: FontWeight.w700,
                        color: VigieColors.green,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      // Toutes les cartes ont la même hauteur, comme dans la maquette. La
      // bande est mesurée ici plutôt que par un IntrinsicHeight : dans un
      // défilement horizontal, celui-ci calcule la hauteur du texte sur une
      // largeur infinie, donc sur une seule ligne, et rogne la dernière.
      SizedBox(
        height: 304,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const PageScrollPhysics(),
          padding: const EdgeInsets.only(
            left: 20,
            right: 20,
            top: 2,
            bottom: 16,
          ),
          itemCount: _cards.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (context, index) =>
              _PreventionCard(data: _cards[index], onTap: onOpen),
        ),
      ),
    ],
  );
}

class _PreventionCardData {
  const _PreventionCardData({
    required this.asset,
    this.image,
    this.disc,
    required this.tag,
    required this.tagColor,
    required this.title,
    required this.text,
    required this.from,
    required this.to,
  });

  final String asset;

  /// Illustration pleine largeur fournie par l'équipe.
  final String? image;

  /// Illustration ronde fournie par l'équipe, posée sur le dégradé.
  final String? disc;
  final String tag;
  final Color tagColor;
  final String title;
  final String text;
  final Color from;
  final Color to;
}

class _PreventionCard extends StatelessWidget {
  const _PreventionCard({required this.data, required this.onTap});

  final _PreventionCardData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 256,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: const Alignment(-0.64, -1),
            end: const Alignment(0.64, 1),
            colors: [data.from, data.to],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: VigieShadows.swipeCard,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (data.image != null)
              // Hauteur fixe : la bande des cartes est mesurée par un
              // IntrinsicHeight, qui ne sait pas déduire la hauteur d'un
              // rapport d'image.
              SizedBox(
                height: 157,
                width: double.infinity,
                child: Image.asset(
                  data.image!,
                  fit: BoxFit.cover,
                  semanticLabel: data.title,
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Center(
                  child: data.disc != null
                      ? VigieFigure.disc(data.disc!, 150)
                      : VigieFigure.asset(data.asset, width: 244, height: 150),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(
                left: 18,
                right: 18,
                top: 4,
                bottom: 18,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: VigieColors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      data.tag,
                      style: vigieText(
                        family: VigieFonts.inter,
                        size: 11,
                        weight: FontWeight.w700,
                        color: data.tagColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data.title,
                    style: vigieText(
                      family: VigieFonts.montserrat,
                      size: 18,
                      weight: FontWeight.w800,
                      letterSpacing: -0.3,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data.text,
                    style: vigieText(
                      family: VigieFonts.inter,
                      size: 13,
                      weight: FontWeight.w500,
                      color: VigieColors.slate,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
