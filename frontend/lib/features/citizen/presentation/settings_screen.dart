import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/server_settings_card.dart';
import '../../../core/i18n/language_picker.dart';
import '../../../core/i18n/language_settings.dart';
import '../../../core/design/stroke_icon.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/router/app_router.dart';
import '../application/citizen_session.dart';
import '../data/locality_repository.dart';

/// Planche 8 — « Paramètres ».
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});


  static const _privacy = <String>[
    'Aucun compte nécessaire pour signaler.',
    'Aucun nom ni numéro de téléphone demandé.',
    'Seule votre localité est enregistrée, jamais votre position GPS.',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locality = ref.watch(selectedLocalityProvider);
    if (locality == null) return const SizedBox.shrink();

    final region = ref.watch(districtNamesProvider).value?[locality.districtId];
    final language = ref.watch(citizenLanguageProvider);

    return Scaffold(
      backgroundColor: VigieColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(
                top: 22,
                left: 20,
                right: 20,
                bottom: 14,
              ),
              decoration: const BoxDecoration(
                color: VigieColors.white,
                border: Border(bottom: BorderSide(color: VigieColors.border)),
              ),
              child: Row(
                children: [
                  VigieRoundButton(
                    paths: VigiePaths.chevronLeft,
                    semanticLabel: 'Retour à l\'accueil',
                    onPressed: () => AppRoutes.goCitizenHome(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Paramètres',
                      style: vigieText(
                        family: VigieFonts.montserrat,
                        size: 22,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionTitle('Ma zone'),
                    const SizedBox(height: 8),
                    _Row(
                      leading: const StrokeIcon(
                        VigiePaths.mapPinSimple,
                        size: 22,
                        color: VigieColors.green,
                      ),
                      title: region == null || region.isEmpty
                          ? locality.name
                          : '${locality.name}, $region',
                      subtitle: 'Messages de prévention de cette zone',
                      minHeight: 60,
                      onTap: () => AppRoutes.goLocality(context),
                    ),
                    const SizedBox(height: 18),
                    const _SectionTitle('Langue'),
                    const SizedBox(height: 8),
                    LanguagePicker(
                      current: language,
                      onSelect: (choice) => ref
                          .read(languageSettingsProvider.notifier)
                          .selectCitizen(choice),
                    ),
                    const SizedBox(height: 18),
                    const _SectionTitle('Confidentialité'),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: VigieColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: VigieColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final text in _privacy) ...[
                            if (text != _privacy.first)
                              const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const StrokeIcon(
                                  VigiePaths.checkRound,
                                  size: 20,
                                  color: VigieColors.green,
                                  strokeWidth: 2.4,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    text,
                                    style: vigieText(
                                      family: VigieFonts.montserrat,
                                      size: 14,
                                      weight: FontWeight.w600,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _SectionTitle('À propos'),
                    const SizedBox(height: 8),
                    _Row(
                      title: 'Règles d\'orientation',
                      minHeight: 52,
                      onTap: () => AppRoutes.goRules(context),
                    ),
                    const SizedBox(height: 18),
                    const _SectionTitle('Service'),
                    const SizedBox(height: 8),
                    const ServerSettingsCard(),
                    const SizedBox(height: 22),
                    Center(
                      child: Column(
                        children: [
                          const VigieWordmark(fontSize: 20),
                          const SizedBox(height: 8),
                          Text(
                            'Version 1.0',
                            style: vigieText(
                              family: VigieFonts.montserrat,
                              size: 12,
                              weight: FontWeight.w600,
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
            VigieBottomNav(
              current: VigieTab.settings,
              onSelect: (tab) => AppRoutes.goTab(context, tab),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label.toUpperCase(),
    style: vigieText(
      family: VigieFonts.montserrat,
      size: 13,
      weight: FontWeight.w800,
      color: VigieColors.slate,
      letterSpacing: 0.5,
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.minHeight,
    required this.onTap,
    this.leading,
    this.subtitle,
  });

  final String title;
  final double minHeight;
  final VoidCallback onTap;
  final Widget? leading;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: VigieColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: VigieColors.border),
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: vigieText(
                      family: VigieFonts.montserrat,
                      size: 15,
                      weight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: vigieText(
                        family: VigieFonts.montserrat,
                        size: 12,
                        weight: FontWeight.w500,
                        color: VigieColors.slate,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            const StrokeIcon(
              VigiePaths.chevronRight,
              size: 18,
              color: VigieColors.slate,
              strokeWidth: 2.4,
            ),
          ],
        ),
      ),
    ),
  );
}

