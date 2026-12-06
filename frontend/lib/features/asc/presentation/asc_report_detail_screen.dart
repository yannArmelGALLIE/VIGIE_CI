import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/design/stroke_icon.dart';
import '../../../core/router/app_router.dart';
import '../../citizen/data/locality_repository.dart';
import '../../reports/data/report_repository.dart';
import '../application/asc_reports.dart';
import '../data/asc_models.dart';
import 'widgets/asc_chrome.dart';

/// Fiche d'un signalement transmis.
///
/// Consultation seule : le niveau est calculé par le serveur, et la
/// validation des alertes appartient au superviseur.
class AscReportDetailScreen extends ConsumerWidget {
  const AscReportDetailScreen({required this.id, super.key});

  final String id;

  static const _levels = {
    'low': ('Faible', Color(0xFF2F9E44)),
    'moderate': ('Modéré', Color(0xFFE6A400)),
    'high': ('Élevé', Color(0xFFD62828)),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(ascReportProvider(id));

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
                  VigieRoundButton(
                    paths: VigiePaths.chevronLeft,
                    semanticLabel: 'Retour à la liste',
                    onPressed: () => AppRoutes.goAscReports(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Signalement',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 20,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (report) {
                AsyncValue(:final error?) => AscStatus(
                  icon: LucideIcons.wifiOff,
                  message: 'Fiche indisponible',
                  detail: error is FormatException
                      ? 'Ce signalement est introuvable.'
                      : 'Le service n\'a pas répondu.',
                  onRetry: () => ref.invalidate(ascReportProvider(id)),
                ),
                AsyncValue(:final value?) => _Detail(report: value),
                _ => const AscStatus(
                  icon: LucideIcons.refreshCw,
                  message: 'Chargement de la fiche…',
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.report});

  final AscReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = AscReportDetailScreen._levels[report.vigilanceLevel];
    final syndrome =
        ref
            .watch(syndromesProvider)
            .value
            ?.where((item) => item.id == report.syndromeId)
            .map((item) => item.name)
            .firstOrNull ??
        report.syndromeId;
    final locality =
        ref
            .watch(localitiesProvider)
            .value
            ?.where((item) => item.id == report.localityId)
            .map((item) => item.name)
            .firstOrNull ??
        report.localityId;
    final created = report.createdAt.toLocal();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        if (level != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: level.$2.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.shieldCheck, size: 22, color: level.$2),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Niveau de vigilance',
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: VigieColors.slate,
                        ),
                      ),
                      Text(
                        level.$1,
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 20,
                          weight: FontWeight.w800,
                          color: level.$2,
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
              _Line(label: 'Référence', value: report.id),
              _Line(
                label: 'Transmis le',
                value:
                    '${created.day}/${created.month}/${created.year} à '
                    '${created.hour.toString().padLeft(2, '0')}h'
                    '${created.minute.toString().padLeft(2, '0')}',
              ),
              _Line(label: 'Syndrome', value: syndrome),
              _Line(label: 'Localité', value: locality),
              _Line(label: 'Date d\'apparition', value: report.onsetDate),
              if (report.ageGroup != null)
                _Line(label: 'Tranche d\'âge', value: report.ageGroup!),
              if (report.sex != null) _Line(label: 'Sexe', value: report.sex!),
              if (report.householdCount != null)
                _Line(
                  label: 'Personnes du foyer',
                  value: '${report.householdCount}',
                ),
              if (report.source != null)
                _Line(label: 'Source', value: report.source!),
              if (report.status != null)
                _Line(label: 'État', value: report.status!, last: true),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AscCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SIGNES DE GRAVITÉ',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 11,
                  weight: FontWeight.w800,
                  color: VigieColors.slate,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              if (report.severityAnswers.isEmpty)
                Text(
                  'Aucun signe de gravité enregistré.',
                  style: vigieText(
                    family: VigieFonts.app,
                    size: 14,
                    weight: FontWeight.w500,
                    color: VigieColors.slate,
                  ),
                )
              else
                for (final entry in report.severityAnswers.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(
                          entry.value
                              ? LucideIcons.triangleAlert
                              : LucideIcons.check,
                          size: 17,
                          color: entry.value
                              ? VigieColors.orangeText
                              : VigieColors.green,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            entry.key,
                            style: vigieText(
                              family: VigieFonts.app,
                              size: 14,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          entry.value ? 'Oui' : 'Non',
                          style: vigieText(
                            family: VigieFonts.app,
                            size: 13.5,
                            weight: FontWeight.w800,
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
        const VigieNote(
          strong: 'Consultation seule',
          text: ' : la validation des alertes revient au superviseur.',
        ),
      ],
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
      crossAxisAlignment: CrossAxisAlignment.start,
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
