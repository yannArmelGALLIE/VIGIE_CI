import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/router/app_router.dart';
import '../../citizen/data/locality_repository.dart';
import '../application/asc_session.dart';
import 'widgets/asc_chrome.dart';

/// Profil de l'agent : ce que le service a renvoyé, rien de plus.
class AscProfileScreen extends ConsumerWidget {
  const AscProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(ascSessionProvider).user;
    if (user == null) return const SizedBox.shrink();

    final locality = ref
        .watch(localitiesProvider)
        .value
        ?.where((item) => item.id == user.localityId)
        .map((item) => item.name)
        .firstOrNull;
    final district = ref
        .watch(districtNamesProvider)
        .value?[user.districtId ?? ''];

    return Scaffold(
      backgroundColor: VigieColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Mon profil',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 22,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const AscBadge(),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                children: [
                  AscCard(
                    child: Row(
                      children: [
                        ClipOval(
                          child: Image.asset(
                            'assets/images/espace_asc.jpg',
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName ?? user.username,
                                style: vigieText(
                                  family: VigieFonts.app,
                                  size: 17,
                                  weight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Agent de santé communautaire',
                                style: vigieText(
                                  family: VigieFonts.app,
                                  size: 13,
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
                  const SizedBox(height: 14),
                  AscCard(
                    child: Column(
                      children: [
                        _Line(label: 'Identifiant', value: user.username),
                        _Line(label: 'Rôle', value: user.role),
                        _Line(
                          label: 'Localité',
                          value: locality ?? user.localityId ?? 'Non fournie',
                        ),
                        _Line(
                          label: 'Zone sanitaire',
                          value: district ?? user.districtId ?? 'Non fournie',
                          last: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Row(
                    icon: LucideIcons.settings,
                    label: 'Paramètres',
                    onTap: () => AppRoutes.goAscSettings(context),
                  ),
                  const SizedBox(height: 10),
                  _Row(
                    icon: LucideIcons.bookOpenCheck,
                    label: 'Règles d\'orientation',
                    onTap: () => AppRoutes.goAscRules(context),
                  ),
                  const SizedBox(height: 18),
                  _Logout(
                    onLogout: () {
                      ref.read(ascSessionProvider.notifier).logout();
                      AppRoutes.goSpaceChoice(context);
                    },
                  ),
                ],
              ),
            ),
            AscNav(
              current: AscTab.profile,
              onSelect: (tab) => AppRoutes.goAscTab(context, tab),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.last = false});

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 10),
    child: Row(
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: vigieText(
              family: VigieFonts.app,
              size: 13,
              weight: FontWeight.w600,
              color: VigieColors.slate,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: vigieText(
              family: VigieFonts.app,
              size: 14,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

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

class _Logout extends StatelessWidget {
  const _Logout({required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Se déconnecter ?'),
          content: const Text(
            'Votre session sera fermée. Les signalements déjà transmis '
            'restent enregistrés.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                onLogout();
              },
              child: const Text('Se déconnecter'),
            ),
          ],
        ),
      ),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: VigieColors.redSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              LucideIcons.logOut,
              size: 18,
              color: VigieColors.redTextDeep,
            ),
            const SizedBox(width: 8),
            Text(
              'Se déconnecter',
              style: vigieText(
                family: VigieFonts.app,
                size: 15,
                weight: FontWeight.w800,
                color: VigieColors.redTextDeep,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
