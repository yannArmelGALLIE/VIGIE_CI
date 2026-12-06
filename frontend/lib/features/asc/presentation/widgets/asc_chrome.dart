import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';

/// Onglets de l'espace agent.
enum AscTab { home, reports, map, profile }

/// Barre de navigation de l'espace agent : même facture que celle du
/// citoyen, avec les quatre entrées prévues pour le terrain.
class AscNav extends StatelessWidget {
  const AscNav({required this.current, required this.onSelect, super.key});

  final AscTab current;
  final ValueChanged<AscTab> onSelect;

  static const _items = <AscTab, (IconData, String)>{
    AscTab.home: (LucideIcons.house, 'Accueil'),
    AscTab.reports: (LucideIcons.clipboardList, 'Signalements'),
    AscTab.map: (LucideIcons.map, 'Carte'),
    AscTab.profile: (LucideIcons.user, 'Profil'),
  };

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      // Barre flottante : elle se détache du fond et laisse respirer le
      // contenu qui défile dessous.
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: VigieColors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: VigieColors.borderSoft),
        boxShadow: vigieShadow(10, 24, const Color(0x1A13254B)),
      ),
      child: Row(
        children: [
          for (final entry in _items.entries)
            Expanded(
              child: Semantics(
                button: true,
                selected: entry.key == current,
                child: GestureDetector(
                  onTap: () => onSelect(entry.key),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        entry.value.$1,
                        size: 21,
                        color: entry.key == current
                            ? VigieColors.green
                            : VigieColors.slateAlt,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        entry.value.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 10.5,
                          weight: entry.key == current
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: entry.key == current
                              ? VigieColors.green
                              : VigieColors.slateAlt,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Pastille « Espace agent », pour qu'on sache toujours où l'on se trouve.
class AscBadge extends StatelessWidget {
  const AscBadge({this.label = 'Espace agent', super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: VigieColors.blueSurface,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(LucideIcons.idCard, size: 13, color: VigieColors.blue),
        const SizedBox(width: 6),
        Text(
          label,
          style: vigieText(
            family: VigieFonts.app,
            size: 12,
            weight: FontWeight.w700,
            color: VigieColors.blue,
          ),
        ),
      ],
    ),
  );
}

/// Carte blanche standard de l'espace agent.
class AscCard extends StatelessWidget {
  const AscCard({required this.child, this.padding, super.key});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding ?? const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: VigieShadows.card,
    ),
    child: child,
  );
}

/// États de chargement, d'erreur et de liste vide, présentés de la même
/// façon partout dans l'espace agent.
class AscStatus extends StatelessWidget {
  const AscStatus({
    required this.icon,
    required this.message,
    this.detail,
    this.onRetry,
    super.key,
  });

  final IconData icon;
  final String message;
  final String? detail;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
    child: Column(
      children: [
        Icon(icon, size: 34, color: VigieColors.slateAlt),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: vigieText(
            family: VigieFonts.app,
            size: 15,
            weight: FontWeight.w700,
          ),
        ),
        if (detail != null) ...[
          const SizedBox(height: 6),
          Text(
            detail!,
            textAlign: TextAlign.center,
            style: vigieText(
              family: VigieFonts.app,
              size: 13,
              weight: FontWeight.w500,
              color: VigieColors.slate,
              height: 1.4,
            ),
          ),
        ],
        if (onRetry != null) ...[
          const SizedBox(height: 14),
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: onRetry,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: VigieColors.greenSurfaceSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Réessayer',
                  style: vigieText(
                    family: VigieFonts.app,
                    size: 14,
                    weight: FontWeight.w800,
                    color: VigieColors.green,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
