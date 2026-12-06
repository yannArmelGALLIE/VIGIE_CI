import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../offline/pending_report.dart';
import '../../offline/report_queue.dart';

/// Bandeau « en attente d'envoi ».
///
/// Il ne s'affiche que s'il reste vraiment quelque chose sur l'appareil, et
/// il ne dit jamais qu'un signalement est transmis tant que le serveur ne
/// l'a pas confirmé.
class PendingBanner extends ConsumerWidget {
  const PendingBanner({this.onOpen, super.key});

  /// Ouvre la liste, pour voir le détail de ce qui attend.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(reportQueueProvider).value ?? const [];
    final waiting = items.where((item) => item.isWaiting).length;
    final failed = items
        .where((item) => item.status == PendingStatus.failed)
        .length;
    if (waiting == 0 && failed == 0) return const SizedBox.shrink();

    final syncing = items.any((item) => item.status == PendingStatus.syncing);
    final alert = failed > 0;
    final ink = alert ? VigieColors.redText : VigieColors.orangeText;
    final surface = alert
        ? VigieColors.redSurface
        : VigieColors.orangeSurfaceSoft;

    return Semantics(
      button: onOpen != null,
      child: GestureDetector(
        onTap: onOpen,
        behavior: HitTestBehavior.opaque,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ink.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Icon(
                alert
                    ? LucideIcons.triangleAlert
                    : syncing
                    ? LucideIcons.refreshCw
                    : LucideIcons.cloudOff,
                size: 20,
                color: ink,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert
                          ? '$failed signalement${failed > 1 ? 's' : ''} '
                                'refusé${failed > 1 ? 's' : ''} par le service'
                          : syncing
                          ? 'Envoi en cours…'
                          : '$waiting signalement${waiting > 1 ? 's' : ''} '
                                'en attente d\'envoi',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 14.5,
                        weight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      alert
                          ? 'Ouvrez la liste pour réessayer.'
                          : 'Gardés sur cet appareil. Ils partiront dès le '
                                'retour du réseau.',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 12.5,
                        weight: FontWeight.w500,
                        color: ink.withValues(alpha: 0.85),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (!alert && !syncing) ...[
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: () => ref
                        .read(reportQueueProvider.notifier)
                        .flush(force: true),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: VigieColors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Envoyer',
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 12.5,
                          weight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
