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
import '../offline/pending_report.dart';
import '../offline/report_queue.dart';
import 'widgets/asc_chrome.dart';
import 'widgets/pending_banner.dart';

/// Liste des signalements transmis par l'agent.
class AscReportsScreen extends ConsumerStatefulWidget {
  const AscReportsScreen({super.key});

  @override
  ConsumerState<AscReportsScreen> createState() => _AscReportsScreenState();
}

class _AscReportsScreenState extends ConsumerState<AscReportsScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _level;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reports = ref.watch(ascReportsProvider);
    final syndromes = ref.watch(syndromesProvider).value ?? const [];
    final localities = ref.watch(localitiesProvider).value ?? const [];
    String localityOf(String id) =>
        localities
            .where((item) => item.id == id)
            .map((item) => item.name)
            .firstOrNull ??
        'Localité';
    String nameOf(String id) =>
        syndromes
            .where((item) => item.id == id)
            .map((item) => item.name)
            .firstOrNull ??
        'Syndrome';

    return Scaffold(
      backgroundColor: VigieColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                children: [
                  VigieRoundButton(
                    paths: VigiePaths.chevronLeft,
                    semanticLabel: 'Retour à l\'accueil',
                    onPressed: () => AppRoutes.goAscHome(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Signalements de la zone',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 20,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Actualiser',
                    child: GestureDetector(
                      onTap: () => ref.invalidate(ascReportsProvider),
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(
                          LucideIcons.refreshCw,
                          size: 20,
                          color: VigieColors.slate,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: VigieColors.white,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: VigieShadows.chip,
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.search,
                      size: 18,
                      color: VigieColors.slate,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _search,
                        onChanged: (value) => setState(() => _query = value),
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 15,
                          weight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: 'Rechercher un syndrome',
                          hintStyle: vigieText(
                            family: VigieFonts.app,
                            size: 15,
                            weight: FontWeight.w500,
                            color: VigieColors.slateAlt,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Row(
                children: [
                  for (final (code, label) in const [
                    (null, 'Tous'),
                    ('low', 'Faible'),
                    ('moderate', 'Modéré'),
                    ('high', 'Élevé'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _Filter(
                        label: label,
                        selected: _level == code,
                        onTap: () => setState(() => _level = code),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: PendingBanner(
                onOpen: () => ref
                    .read(reportQueueProvider.notifier)
                    .flush(force: true),
              ),
            ),
            Expanded(
              child: switch (reports) {
                AsyncValue(:final error?) => AscStatus(
                  icon: LucideIcons.wifiOff,
                  message: 'Liste indisponible',
                  detail: error is FormatException
                      ? 'Les données reçues ne sont pas valides.'
                      : 'Le service n\'a pas répondu. Vérifiez la connexion.',
                  onRetry: () => ref.invalidate(ascReportsProvider),
                ),
                AsyncValue(:final value?) => _List(
                  reports: _filter(value, nameOf),
                  pending: ref.watch(reportQueueProvider).value ?? const [],
                  nameOf: nameOf,
                  localityOf: localityOf,
                  empty: value.isEmpty,
                  onRefresh: () async {
                    ref.invalidate(ascReportsProvider);
                    await ref
                        .read(reportQueueProvider.notifier)
                        .flush(force: true);
                  },
                  onRetry: (id) =>
                      ref.read(reportQueueProvider.notifier).retry(id),
                  onDiscard: (id) =>
                      ref.read(reportQueueProvider.notifier).discard(id),
                ),
                _ => const AscStatus(
                  icon: LucideIcons.refreshCw,
                  message: 'Chargement de vos signalements…',
                ),
              },
            ),
            AscNav(
              current: AscTab.reports,
              onSelect: (tab) => AppRoutes.goAscTab(context, tab),
            ),
          ],
        ),
      ),
    );
  }

  List<AscReport> _filter(
    List<AscReport> reports,
    String Function(String) nameOf,
  ) => reports
      .where(
        (item) =>
            (_level == null || item.vigilanceLevel == _level) &&
            (_query.isEmpty ||
                nameOf(item.syndromeId)
                    .toLowerCase()
                    .contains(_query.toLowerCase())),
      )
      .toList(growable: false);
}

class _Filter extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? VigieColors.green : VigieColors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? VigieColors.green : VigieColors.borderMid,
          ),
        ),
        child: Text(
          label,
          style: vigieText(
            family: VigieFonts.app,
            size: 13,
            weight: FontWeight.w700,
            color: selected ? VigieColors.white : VigieColors.inkSoft,
          ),
        ),
      ),
    ),
  );
}

class _List extends StatelessWidget {
  const _List({
    required this.reports,
    required this.pending,
    required this.nameOf,
    required this.localityOf,
    required this.empty,
    required this.onRefresh,
    required this.onRetry,
    required this.onDiscard,
  });

  final List<AscReport> reports;

  /// Signalements encore sur l'appareil : ils passent en tête, pour qu'on
  /// voie tout de suite ce qui n'est pas parti.
  final List<PendingReport> pending;
  final String Function(String) nameOf;
  final String Function(String) localityOf;
  final bool empty;
  final Future<void> Function() onRefresh;
  final void Function(String localId) onRetry;
  final void Function(String localId) onDiscard;

  @override
  Widget build(BuildContext context) {
    final local = pending
        .where((item) => item.status != PendingStatus.synced)
        .toList(growable: false);

    if (empty && local.isEmpty) {
      return const AscStatus(
        icon: LucideIcons.clipboardList,
        message: 'Aucun signalement dans votre zone',
        detail: 'Les signalements apparaîtront ici après leur envoi.',
      );
    }
    if (reports.isEmpty && local.isEmpty) {
      return const AscStatus(
        icon: LucideIcons.search,
        message: 'Aucun signalement ne correspond',
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        itemCount: local.length + reports.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => index < local.length
            ? _PendingRow(
                report: local[index],
                syndrome: local[index].syndromeId == null
                    ? 'Signalement'
                    : nameOf(local[index].syndromeId!),
                onRetry: () => onRetry(local[index].localId),
                onDiscard: () => onDiscard(local[index].localId),
              )
            : _Row(
                report: reports[index - local.length],
                syndrome: nameOf(reports[index - local.length].syndromeId),
                locality: localityOf(
                  reports[index - local.length].localityId,
                ),
              ),
      ),
    );
  }
}

/// Ligne d'un signalement encore sur l'appareil.
class _PendingRow extends StatelessWidget {
  const _PendingRow({
    required this.report,
    required this.syndrome,
    required this.onRetry,
    required this.onDiscard,
  });

  final PendingReport report;
  final String syndrome;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final failed = report.status == PendingStatus.failed;
    final ink = failed ? VigieColors.redText : VigieColors.orangeText;
    final date = report.createdAt.toLocal();

    return AscCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                failed
                    ? LucideIcons.triangleAlert
                    : report.status == PendingStatus.syncing
                    ? LucideIcons.refreshCw
                    : LucideIcons.cloudOff,
                size: 18,
                color: ink,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      syndrome,
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 15.5,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Saisi le ${date.day}/${date.month}/${date.year} · '
                      '${failed ? 'refusé par le service' : report.status == PendingStatus.syncing ? 'envoi en cours' : 'en attente d\'envoi'}',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (failed) ...[
            if (report.lastError != null) ...[
              const SizedBox(height: 8),
              Text(
                report.lastError!,
                style: vigieText(
                  family: VigieFonts.app,
                  size: 12.5,
                  weight: FontWeight.w500,
                  color: VigieColors.slate,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                _SmallButton(label: 'Réessayer', onTap: onRetry),
                const SizedBox(width: 10),
                _SmallButton(
                  label: 'Abandonner',
                  danger: true,
                  onTap: onDiscard,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: danger ? VigieColors.redSurface : VigieColors.greenSurfaceSoft,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: vigieText(
            family: VigieFonts.app,
            size: 13,
            weight: FontWeight.w800,
            color: danger ? VigieColors.redText : VigieColors.green,
          ),
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.report,
    required this.syndrome,
    required this.locality,
  });

  final AscReport report;
  final String syndrome;
  final String locality;

  static const _levels = {
    'low': ('Faible', Color(0xFF2F9E44)),
    'moderate': ('Modéré', Color(0xFFE6A400)),
    'high': ('Élevé', Color(0xFFD62828)),
  };

  @override
  Widget build(BuildContext context) {
    final level = _levels[report.vigilanceLevel];
    final date = report.createdAt.toLocal();

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => AppRoutes.goAscReportDetail(context, report.id),
        behavior: HitTestBehavior.opaque,
        child: AscCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      syndrome,
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 15.5,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$locality · ${date.day}/${date.month}/${date.year}'
                      '${report.status == null ? '' : ' · ${report.status}'}',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 12.5,
                        weight: FontWeight.w500,
                        color: VigieColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              if (level != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: level.$2.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    level.$1,
                    style: vigieText(
                      family: VigieFonts.app,
                      size: 12,
                      weight: FontWeight.w800,
                      color: level.$2,
                    ),
                  ),
                ),
              const SizedBox(width: 6),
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
}
