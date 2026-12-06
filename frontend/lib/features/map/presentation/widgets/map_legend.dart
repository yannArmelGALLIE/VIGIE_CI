import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../map_vigilance.dart';

/// Légende permanente des niveaux de vigilance.
class MapLegend extends StatelessWidget {
  const MapLegend({required this.published, super.key});

  /// Vrai quand les niveaux viennent de la carte publiée par le service.
  final bool published;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Légende des niveaux de vigilance',
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: VigieColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: VigieShadows.chip,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'NIVEAU DE VIGILANCE',
            style: vigieText(
              family: VigieFonts.montserrat,
              size: 10,
              weight: FontWeight.w800,
              color: VigieColors.slate,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          for (final (label, color) in MapVigilance.legendFor(
            published: published,
          )) ...[
            if (label != MapVigilance.legendFor(published: published).first.$1)
              const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: vigieText(
                    family: VigieFonts.montserrat,
                    size: 12,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}
