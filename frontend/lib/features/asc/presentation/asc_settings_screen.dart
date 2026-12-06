import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/config/server_settings_card.dart';
import '../../../core/i18n/language_picker.dart';
import '../../../core/i18n/language_settings.dart';
import '../../../core/design/stroke_icon.dart';
import '../../../core/router/app_router.dart';
import '../application/asc_session.dart';
import 'widgets/asc_chrome.dart';

class AscSettingsScreen extends ConsumerWidget {
  const AscSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: VigieColors.surface,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
            child: Row(
              children: [
                VigieRoundButton(
                  paths: VigiePaths.chevronLeft,
                  semanticLabel: 'Retour au profil',
                  onPressed: () => AppRoutes.goAscProfile(context),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Paramètres',
                    style: vigieText(
                      family: VigieFonts.app,
                      size: 22,
                      weight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              children: [
                const AscCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'À propos',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: VigieColors.ink,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'VIGIE CI · Application de surveillance sanitaire '
                        'communautaire',
                        style: TextStyle(
                          fontSize: 14,
                          color: VigieColors.slate,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Version 1.0',
                        style: TextStyle(
                          fontSize: 14,
                          color: VigieColors.slate,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const _Language(),
                const SizedBox(height: 14),
                _Row(
                  icon: LucideIcons.bookOpenCheck,
                  label: 'Règles d\'orientation',
                  onTap: () => AppRoutes.goAscRules(context),
                ),
                const SizedBox(height: 14),
                const ServerSettingsCard(),
                const SizedBox(height: 14),
                AscCard(
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.shieldCheck,
                        color: VigieColors.green,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Les permissions sont vérifiées par le service '
                          'backend.',
                          style: vigieText(
                            family: VigieFonts.app,
                            size: 14,
                            weight: FontWeight.w600,
                            color: VigieColors.slate,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                VigieCta(
                  label: 'Se déconnecter',
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Se déconnecter ?'),
                      content: const Text(
                        'Votre session professionnelle sera fermée.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: const Text('Annuler'),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            ref.read(ascSessionProvider.notifier).logout();
                            AppRoutes.goSpaceChoice(context);
                          },
                          child: const Text('Se déconnecter'),
                        ),
                      ],
                    ),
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

/// Choix de la langue, partagé avec l'espace citoyen.
class _Language extends ConsumerWidget {
  const _Language();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(ascLanguageProvider);
    return AscCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Langue',
            style: vigieText(
              family: VigieFonts.app,
              size: 16,
              weight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          LanguagePicker(
            current: current,
            onSelect: (choice) => ref
                .read(languageSettingsProvider.notifier)
                .selectAsc(choice),
          ),
        ],
      ),
    );
  }
}

/// Ligne cliquable des paramètres.
class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AscCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: VigieColors.green),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: vigieText(
                  family: VigieFonts.app,
                  size: 15,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: VigieColors.slateAlt,
            ),
          ],
        ),
      ),
    ),
  );
}
