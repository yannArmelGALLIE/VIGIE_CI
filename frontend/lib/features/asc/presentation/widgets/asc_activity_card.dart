import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../application/asc_activity.dart';
import '../../data/asc_models.dart';
import 'asc_chrome.dart';

/// Couleurs propres à chaque colonne de la carte d'activité.
const _bucketInk = {
  ActivityBucket.sent: Color(0xFF237A34),
  ActivityBucket.pending: Color(0xFFB4651F),
  ActivityBucket.treated: Color(0xFF1F4E9C),
};

const _bucketSurface = {
  ActivityBucket.sent: Color(0xFFE7F5EA),
  ActivityBucket.pending: Color(0xFFFDEEE2),
  ActivityBucket.treated: Color(0xFFE4EDFF),
};

const _bucketLabel = {
  ActivityBucket.sent: 'Transmis',
  ActivityBucket.pending: 'En attente',
  ActivityBucket.treated: 'Traités',
};

const _months = [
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

/// Carte « Activité de la zone » : tout ce qu'elle affiche est calculé sur
/// les signalements réellement transmis.
///
/// Le service renvoie les signalements de **toute la localité** de l'agent,
/// pas seulement les siens : le titre le dit, pour ne pas lui attribuer le
/// travail de ses collègues.
class AscActivityCard extends StatefulWidget {
  const AscActivityCard({
    required this.reports,
    required this.onCount,
    this.onRetry,
    super.key,
  });

  /// Signalements de l'agent, avec leurs états de chargement.
  final AsyncValue<List<AscReport>> reports;

  /// Ouvre la liste filtrée quand on touche un compteur.
  final void Function(ActivityBucket bucket) onCount;

  final VoidCallback? onRetry;

  @override
  State<AscActivityCard> createState() => _AscActivityCardState();
}

class _AscActivityCardState extends State<AscActivityCard> {
  ActivityPeriod _period = ActivityPeriod.week;
  ActivityBucket _bucket = ActivityBucket.sent;
  int? _bar;

  @override
  Widget build(BuildContext context) {
    final reports = widget.reports;
    final items = reports.value;

    if (reports.hasError) {
      return AscCard(
        child: AscStatus(
          icon: LucideIcons.wifiOff,
          message: 'Activité indisponible',
          detail:
              'Le service n\'a pas répondu. Vos signalements restent '
              'enregistrés côté serveur.',
          onRetry: widget.onRetry,
        ),
      );
    }
    if (items == null) {
      return const AscCard(
        child: AscStatus(
          icon: LucideIcons.refreshCw,
          message: 'Chargement de votre activité…',
        ),
      );
    }

    final data = ActivityData.from(items, _period, DateTime.now());
    final still = MediaQuery.disableAnimationsOf(context);
    final series = data.series(_bucket);
    final selected = _bar == null || _bar! >= series.length ? null : _bar;

    return AscCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Activité de la zone',
                  style: vigieText(
                    family: VigieFonts.app,
                    size: 16.5,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
              _PeriodSwitch(
                period: _period,
                onSelect: (period) => setState(() {
                  _period = period;
                  _bar = null;
                }),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            const _Empty()
          else ...[
            Row(
              children: [
                for (final bucket in ActivityBucket.values) ...[
                  if (bucket != ActivityBucket.sent) const SizedBox(width: 10),
                  Expanded(
                    child: _Counter(
                      bucket: bucket,
                      // Sans état renvoyé par le service, on n'invente pas
                      // de répartition : la colonne reste vide.
                      value: bucket == ActivityBucket.sent ||
                              data.statusAvailable
                          ? '${data.total(bucket)}'
                          : '—',
                      selected: _bucket == bucket,
                      enabled:
                          bucket == ActivityBucket.sent ||
                          data.statusAvailable,
                      still: still,
                      onTap: () => setState(() {
                        if (_bucket == bucket) {
                          widget.onCount(bucket);
                        } else {
                          _bucket = bucket;
                          _bar = null;
                        }
                      }),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            _Chart(
              values: series,
              labels: data.labels,
              accent: _bucketInk[_bucket]!,
              selected: selected,
              still: still,
              onSelect: (index) =>
                  setState(() => _bar = _bar == index ? null : index),
            ),
            const SizedBox(height: 12),
            Text(
              selected == null
                  ? _summary(data)
                  : _detail(data, series[selected], selected),
              style: vigieText(
                family: VigieFonts.app,
                size: 12.5,
                weight: FontWeight.w600,
                color: VigieColors.slate,
                height: 1.35,
              ),
            ),
            if (!data.statusAvailable) ...[
              const SizedBox(height: 6),
              Text(
                'Le service ne fournit pas encore l\'état des signalements.',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 11.5,
                  weight: FontWeight.w500,
                  color: VigieColors.slateAlt,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  String _summary(ActivityData data) {
    final total = data.total(_bucket);
    final unit = total == 1 ? 'signalement' : 'signalements';
    final base = '$total $unit sur ${_period.days} jours';
    if (_bucket != ActivityBucket.sent) return base;
    final delta = data.delta;
    if (delta == 0) {
      return '$base · stable par rapport à la période précédente';
    }
    final sign = delta > 0 ? '+' : '−';
    return '$base · $sign${delta.abs()} par rapport à la période précédente';
  }

  String _detail(ActivityData data, int value, int index) {
    final date = data.dates[index];
    final unit = value == 1 ? 'signalement' : 'signalements';
    final label = _period == ActivityPeriod.week
        ? 'le ${date.day} ${_months[date.month - 1]}'
        : 'semaine du ${date.day} ${_months[date.month - 1]}';
    return '$value $unit · $label';
  }
}

/// Sélecteur « 7 jours » / « 30 jours ».
class _PeriodSwitch extends StatelessWidget {
  const _PeriodSwitch({required this.period, required this.onSelect});

  final ActivityPeriod period;
  final ValueChanged<ActivityPeriod> onSelect;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: VigieColors.chipNeutral,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in ActivityPeriod.values)
          Semantics(
            button: true,
            selected: item == period,
            child: GestureDetector(
              onTap: () => onSelect(item),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: item == period
                      ? VigieColors.white
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: item == period ? VigieShadows.chip : null,
                ),
                child: Text(
                  item.label,
                  style: vigieText(
                    family: VigieFonts.app,
                    size: 12,
                    weight: FontWeight.w700,
                    color: item == period
                        ? VigieColors.ink
                        : VigieColors.slateAlt,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Un des trois compteurs, qui choisit aussi la série du graphique.
class _Counter extends StatelessWidget {
  const _Counter({
    required this.bucket,
    required this.value,
    required this.selected,
    required this.enabled,
    required this.still,
    required this.onTap,
  });

  final ActivityBucket bucket;
  final String value;
  final bool selected;
  final bool enabled;
  final bool still;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = _bucketInk[bucket]!;
    final label = _bucketLabel[bucket]!;

    return Semantics(
      button: enabled,
      selected: selected,
      label: '$label : $value',
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: still ? Duration.zero : const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? _bucketSurface[bucket]! : VigieColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? ink : VigieColors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                value,
                style: vigieText(
                  family: VigieFonts.app,
                  size: 24,
                  weight: FontWeight.w800,
                  color: enabled ? ink : VigieColors.slateFaint,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: vigieText(
                  family: VigieFonts.app,
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: enabled ? VigieColors.slate : VigieColors.slateFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Histogramme de la série choisie. Les barres sont tactiles.
class _Chart extends StatelessWidget {
  const _Chart({
    required this.values,
    required this.labels,
    required this.accent,
    required this.selected,
    required this.still,
    required this.onSelect,
  });

  final List<int> values;
  final List<String> labels;
  final Color accent;
  final int? selected;
  final bool still;
  final ValueChanged<int> onSelect;

  static const _maxBar = 78.0;
  static const _minBar = 6.0;

  @override
  Widget build(BuildContext context) {
    final peak = values.fold(0, (previous, value) => value > previous ? value : previous);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var index = 0; index < values.length; index++) ...[
          if (index != 0) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              button: true,
              selected: index == selected,
              label: '${labels[index]} : ${values[index]}',
              child: GestureDetector(
                onTap: () => onSelect(index),
                behavior: HitTestBehavior.opaque,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      values[index] == 0 ? '' : '${values[index]}',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 11,
                        weight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 3),
                    AnimatedContainer(
                      duration: still
                          ? Duration.zero
                          : const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      height: peak == 0
                          ? _minBar
                          : _minBar + (_maxBar - _minBar) * values[index] / peak,
                      decoration: BoxDecoration(
                        color: values[index] == 0
                            ? VigieColors.trackNeutral
                            : accent.withValues(
                                alpha: selected == null || selected == index
                                    ? 1
                                    : 0.35,
                              ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labels[index],
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 11,
                        weight: index == selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: index == selected
                            ? VigieColors.ink
                            : VigieColors.slateAlt,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: VigieColors.greenSurfaceSoft,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: const Icon(
          LucideIcons.clipboardList,
          size: 20,
          color: VigieColors.green,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          'Aucun signalement dans votre zone pour le moment. Le premier '
          'envoi apparaîtra ici.',
          style: vigieText(
            family: VigieFonts.app,
            size: 13.5,
            weight: FontWeight.w500,
            color: VigieColors.slate,
            height: 1.4,
          ),
        ),
      ),
    ],
  );
}
