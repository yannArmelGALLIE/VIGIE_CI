import 'package:material_ui/material_ui.dart';

import '../../../../core/design/stroke_icon.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets.dart';
import '../../data/map_models.dart';
import '../map_vigilance.dart';

/// Fiche d'une localité : niveau publié, date de mise à jour et messages de
/// prévention. Aucun signalement individuel n'y apparaît.
class LocalitySheet extends StatelessWidget {
  const LocalitySheet({
    required this.locality,
    required this.onClose,
    required this.onPrevention,
    super.key,
  });

  final MapLocalityHealth locality;
  final VoidCallback onClose;
  final VoidCallback onPrevention;

  static const _months = [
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

  static String _date(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${_months[local.month - 1]} ${local.year} à '
        '${hour}h$minute';
  }

  @override
  Widget build(BuildContext context) {
    final color = MapVigilance.color(locality.vigilanceLevel);
    final district = locality.districtName;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
      decoration: BoxDecoration(
        color: VigieColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: VigieShadows.hero,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: VigieColors.borderMid,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      locality.name,
                      style: vigieText(
                        family: VigieFonts.montserrat,
                        size: 21,
                        weight: FontWeight.w800,
                      ),
                    ),
                    if (district != null && district.isNotEmpty)
                      Text(
                        district,
                        style: vigieText(
                          family: VigieFonts.montserrat,
                          size: 13,
                          weight: FontWeight.w600,
                          color: VigieColors.slate,
                        ),
                      ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: 'Fermer la fiche',
                child: GestureDetector(
                  onTap: onClose,
                  behavior: HitTestBehavior.opaque,
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: StrokeIcon(
                        VigiePaths.chevronDown,
                        size: 22,
                        color: VigieColors.slate,
                        strokeWidth: 2.4,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (locality.hasHealthData) ...[
            Text(
              'NIVEAU DE VIGILANCE',
              style: vigieText(
                family: VigieFonts.montserrat,
                size: 11,
                weight: FontWeight.w800,
                color: VigieColors.slate,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                MapVigilance.label(locality),
                style: vigieText(
                  family: VigieFonts.montserrat,
                  size: 15,
                  weight: FontWeight.w800,
                  color: VigieColors.white,
                ),
              ),
            ),
            if (locality.updatedAt != null) ...[
              const SizedBox(height: 10),
              Text(
                'Mis à jour le ${_date(locality.updatedAt!)}',
                style: vigieText(
                  family: VigieFonts.montserrat,
                  size: 12,
                  weight: FontWeight.w600,
                  color: VigieColors.slate,
                ),
              ),
            ],
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StrokeIcon(
                  VigiePaths.infoSmall,
                  size: 18,
                  color: VigieColors.slate,
                  strokeWidth: 2.2,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Aucune information sanitaire disponible',
                    style: vigieText(
                      family: VigieFonts.montserrat,
                      size: 14,
                      weight: FontWeight.w600,
                      color: VigieColors.inkSoft,
                    ),
                  ),
                ),
              ],
            ),
          if (locality.preventionTitles.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'MESSAGES DE PRÉVENTION',
              style: vigieText(
                family: VigieFonts.montserrat,
                size: 11,
                weight: FontWeight.w800,
                color: VigieColors.slate,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            for (final title in locality.preventionTitles)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StrokeIcon(
                      VigiePaths.checkRound,
                      size: 18,
                      color: VigieColors.green,
                      strokeWidth: 2.2,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: vigieText(
                          family: VigieFonts.montserrat,
                          size: 14,
                          weight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            VigieCta(
              label: 'Voir les messages',
              onPressed: onPrevention,
              height: 50,
              fontSize: 15,
            ),
          ],
          const SizedBox(height: 12),
          const VigieNote(
            strong: 'Carte publique',
            text: ' : aucun signalement individuel n\'y figure.',
          ),
        ],
      ),
    );
  }
}
