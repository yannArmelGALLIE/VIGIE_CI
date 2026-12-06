import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/router/app_router.dart';
import '../offline/report_queue.dart';
import 'widgets/asc_chrome.dart';

/// Confirmation d'un signalement **enregistré sur l'appareil**.
///
/// Écran distinct de celui de vigilance, et c'est volontaire : hors ligne,
/// aucun niveau n'a été calculé par le serveur, et rien ne doit laisser
/// croire que le signalement est parti.
class AscSavedScreen extends ConsumerWidget {
  const AscSavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingCountProvider);

    return Scaffold(
      backgroundColor: VigieColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const VigieWordmark(fontSize: 19),
              const Spacer(),
              Container(
                width: 86,
                height: 86,
                decoration: const BoxDecoration(
                  color: VigieColors.orangeSurfaceSoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  LucideIcons.cloudOff,
                  size: 38,
                  color: VigieColors.orangeText,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Enregistré sur cet appareil',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 27,
                  weight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Le service n\'a pas pu l\'enregistrer tout de suite. Le '
                'signalement est gardé en entier : vous n\'aurez rien à '
                'ressaisir.',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 15.5,
                  weight: FontWeight.w500,
                  color: VigieColors.slate,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              AscCard(
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.refreshCw,
                      size: 20,
                      color: VigieColors.blue,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        pending <= 1
                            ? 'Il partira tout seul dès que le service '
                                  'répondra.'
                            : '$pending signalements attendent. Ils partiront '
                                  'tout seuls dès que le service répondra.',
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 14,
                          weight: FontWeight.w600,
                          color: VigieColors.inkSoft,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Le niveau de vigilance sera calculé par le service à la '
                'réception : il n\'est pas décidé sur le téléphone.',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 13,
                  weight: FontWeight.w500,
                  color: VigieColors.slateAlt,
                  height: 1.4,
                ),
              ),
              const Spacer(),
              VigieCta(
                label: 'Nouveau signalement',
                height: 58,
                fontSize: 17,
                fontFamily: VigieFonts.app,
                fontWeight: FontWeight.w800,
                onPressed: () => AppRoutes.goAscReport(context),
              ),
              const SizedBox(height: 10),
              Center(
                child: Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: () => AppRoutes.goAscHome(context),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'Retour à l\'accueil',
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 15,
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
      ),
    );
  }
}
