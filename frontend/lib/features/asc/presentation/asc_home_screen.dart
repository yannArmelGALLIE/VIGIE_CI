import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/figures.dart';
import '../../../core/design/stroke_icon.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/router/app_router.dart';
import '../../citizen/data/locality_repository.dart';
import '../../map/presentation/map_vigilance.dart';
import '../../prevention/data/prevention_models.dart';
import '../../reports/data/report_repository.dart';
import '../application/asc_reports.dart';
import '../application/asc_session.dart';
import '../application/asc_zone.dart';
import '../data/asc_models.dart';
import 'widgets/asc_activity_card.dart';
import '../../prevention/application/zone_messages.dart';
import 'widgets/asc_chrome.dart';
import 'widgets/pending_banner.dart';

/// Accueil de l'agent : son activité réelle, ses actions de terrain et les
/// informations sanitaires de sa zone. Pensé pour un usage rapide, debout,
/// au village.
class AscHomeScreen extends ConsumerWidget {
  const AscHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(ascSessionProvider).user;
    if (user == null) return const SizedBox.shrink();

    final reports = ref.watch(ascReportsProvider);
    final messages = ref.watch(zoneMessagesProvider);
    final localities = ref.watch(localitiesProvider).value;
    final zone = localities
        ?.where((item) => item.id == user.localityId)
        .map((item) => item.name)
        .firstOrNull;
    // La cloche n'invente rien : elle s'allume quand le service a publié un
    // message que l'agent n'a pas encore ouvert.
    final unread = ref.watch(unreadCountProvider);

    return Scaffold(
      backgroundColor: VigieColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(
              unread: unread,
              onAlerts: () => AppRoutes.goAscPrevention(context),
              onProfile: () => AppRoutes.goAscProfile(context),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(ascReportsProvider);
                  ref.invalidate(zoneMessagesProvider);
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  children: [
                    _Identity(user: user, zone: zone),
                    const SizedBox(height: 18),
                    PendingBanner(
                      onOpen: () => AppRoutes.goAscReports(context),
                    ),
                    const _ZoneVigilance(),
                    const SizedBox(height: 12),
                    AscActivityCard(
                      reports: reports,
                      onCount: (bucket) => AppRoutes.goAscReports(context),
                      onRetry: () => ref.invalidate(ascReportsProvider),
                    ),
                    const SizedBox(height: 14),
                    _NewReportCard(
                      onTap: () => AppRoutes.goAscReport(context),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _Action(
                            image: 'assets/images/asc_liste.jpg',
                            label: 'Signalements\nde la zone',
                            onTap: () => AppRoutes.goAscReports(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Action(
                            image: 'assets/images/asc_carte.jpg',
                            label: 'Carte\nsanitaire',
                            onTap: () => AppRoutes.goAscMap(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Action(
                            image: 'assets/images/asc_prevention.jpg',
                            label: 'Conseils\nprévention',
                            onTap: () => AppRoutes.goAscPrevention(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _SectionTitle(
                      title: 'Derniers signalements',
                      action: 'Tout voir',
                      onAction: () => AppRoutes.goAscReports(context),
                    ),
                    const SizedBox(height: 10),
                    _LatestReports(reports: reports),
                    const SizedBox(height: 20),
                    _SectionTitle(
                      title: 'Informations de la zone',
                      action: 'Tout voir',
                      onAction: () => AppRoutes.goAscPrevention(context),
                    ),
                    const SizedBox(height: 10),
                    _ZoneMessages(messages: messages),
                  ],
                ),
              ),
            ),
            AscNav(
              current: AscTab.home,
              onSelect: (tab) => AppRoutes.goAscTab(context, tab),
            ),
          ],
        ),
      ),
    );
  }
}

/// A. En-tête : repère de marque, alertes et profil.
class _Header extends StatelessWidget {
  const _Header({
    required this.unread,
    required this.onAlerts,
    required this.onProfile,
  });

  /// Messages publiés que l'agent n'a pas encore ouverts.
  final int unread;
  final VoidCallback onAlerts;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
    child: Row(
      children: [
        const VigieWordmark(fontSize: 19),
        const SizedBox(width: 10),
        const AscBadge(),
        const Spacer(),
        Semantics(
          button: true,
          label: unread > 0
              ? 'Alertes, $unread message à lire'
              : 'Alertes de la zone',
          child: GestureDetector(
            onTap: onAlerts,
            behavior: HitTestBehavior.opaque,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: VigieColors.white,
                    shape: BoxShape.circle,
                    boxShadow: VigieShadows.chip,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    LucideIcons.bell,
                    size: 19,
                    color: VigieColors.inkSoft,
                  ),
                ),
                if (unread > 0)
                  Positioned(
                    top: 2,
                    right: 2,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: VigieColors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: VigieColors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        VigieRoundButton(
          paths: VigiePaths.user,
          semanticLabel: 'Mon profil',
          size: 42,
          iconSize: 19,
          shadow: VigieShadows.chip,
          onPressed: onProfile,
        ),
      ],
    ),
  );
}

/// B. Identité de l'agent : salutation, rôle et zone d'affectation.
class _Identity extends StatelessWidget {
  const _Identity({required this.user, required this.zone});

  final AscUser user;
  final String? zone;

  @override
  Widget build(BuildContext context) {
    final first = user.fullName?.trim().split(' ').first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          first == null ? 'Bonjour' : 'Bonjour, $first',
          style: vigieText(
            family: VigieFonts.app,
            size: 26,
            weight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            // Le contrat ne prévoit pas de matricule : l'identifiant de
            // connexion est la seule référence fournie.
            _Chip(
              label: 'ASC · ${user.username}',
              ink: VigieColors.blue,
              surface: VigieColors.blueSurfaceSoft,
            ),
            if (zone != null)
              _Chip(
                label: zone!,
                ink: VigieColors.orangeText,
                surface: VigieColors.orangeSurfaceSoft,
                icon: LucideIcons.mapPin,
              ),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.ink,
    required this.surface,
    this.icon,
  });

  final String label;
  final Color ink;
  final Color surface;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: ink),
          const SizedBox(width: 5),
        ],
        Text(
          label,
          style: vigieText(
            family: VigieFonts.app,
            size: 12,
            weight: FontWeight.w700,
            color: ink,
          ),
        ),
      ],
    ),
  );
}

/// D. Vigilance de la zone, telle que le service la publie.
class _ZoneVigilance extends ConsumerWidget {
  const _ZoneVigilance();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(ascZoneHealthProvider);
    final zone = health.value;

    if (health.isLoading) {
      return const AscCard(
        child: AscStatus(
          icon: LucideIcons.refreshCw,
          message: 'Chargement de la vigilance de la zone…',
        ),
      );
    }
    if (health.hasError || zone == null || !zone.hasHealthData) {
      return const AscCard(
        child: AscStatus(
          icon: LucideIcons.info,
          message: 'Aucune information sanitaire disponible',
          detail: 'Le service ne publie pas de niveau pour votre zone.',
        ),
      );
    }

    final color = MapVigilance.color(zone.vigilanceLevel);
    final updated = zone.updatedAt?.toLocal();

    return Semantics(
      button: true,
      label: 'Vigilance de la zone, ouvrir la carte sanitaire',
      child: GestureDetector(
        onTap: () => AppRoutes.goAscMap(context),
        behavior: HitTestBehavior.opaque,
        child: AscCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            children: [
              _HeartBeat(tint: color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'VIGILANCE DE LA ZONE',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: VigieColors.slateMuted,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      MapVigilance.label(zone),
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 20,
                        weight: FontWeight.w800,
                        color: color,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      updated == null
                          ? zone.name
                          : '${zone.name} · mis à jour le ${updated.day}/'
                                '${updated.month}/${updated.year}',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 11.5,
                        weight: FontWeight.w500,
                        color: VigieColors.slateAlt,
                      ),
                    ),
                  ],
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
}

/// Cœur de l'illustration fournie, qui bat doucement.
class _HeartBeat extends StatefulWidget {
  const _HeartBeat({required this.tint});

  final Color tint;

  @override
  State<_HeartBeat> createState() => _HeartBeatState();
}

class _HeartBeatState extends State<_HeartBeat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final heart = Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: widget.tint.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/gravite_coeur.jpg',
        fit: BoxFit.cover,
      ),
    );

    if (still) return heart;

    return AnimatedBuilder(
      animation: CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      builder: (context, child) => Transform.scale(
        scale: 1 + 0.07 * _controller.value,
        child: child,
      ),
      child: heart,
    );
  }
}

/// F. Entrée principale : un nouveau signalement.
class _NewReportCard extends StatelessWidget {
  const _NewReportCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Nouveau signalement',
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [VigieColors.greenAccent, VigieColors.greenDark],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: vigieShadow(
            12,
            24,
            VigieColors.greenDark.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/asc_nouveau.jpg',
                width: 52,
                height: 52,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nouveau signalement',
                    style: vigieText(
                      family: VigieFonts.app,
                      size: 18,
                      weight: FontWeight.w800,
                      color: VigieColors.white,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Quelques questions, moins d\'une minute.',
                    style: vigieText(
                      family: VigieFonts.app,
                      size: 13,
                      weight: FontWeight.w500,
                      color: VigieColors.white.withValues(alpha: 0.9),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: VigieColors.white.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const StrokeIcon(
                VigiePaths.arrowRight,
                size: 18,
                color: VigieColors.white,
                strokeWidth: 2.4,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// G. Les trois autres gestes du quotidien, avec les illustrations fournies.
class _Action extends StatelessWidget {
  const _Action({
    required this.image,
    required this.label,
    required this.onTap,
  });

  final String image;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label.replaceAll('\n', ' '),
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: VigieColors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: VigieShadows.chip,
        ),
        child: Column(
          children: [
            ClipOval(
              child: Image.asset(
                image,
                width: 46,
                height: 46,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              label,
              textAlign: TextAlign.center,
              style: vigieText(
                family: VigieFonts.app,
                size: 12.5,
                weight: FontWeight.w700,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: vigieText(
            family: VigieFonts.app,
            size: 16.5,
            weight: FontWeight.w800,
          ),
        ),
      ),
      Semantics(
        button: true,
        child: GestureDetector(
          onTap: onAction,
          behavior: HitTestBehavior.opaque,
          child: Text(
            action,
            style: vigieText(
              family: VigieFonts.app,
              size: 13.5,
              weight: FontWeight.w800,
              color: VigieColors.green,
            ),
          ),
        ),
      ),
    ],
  );
}

/// H. Les trois derniers signalements transmis.
class _LatestReports extends ConsumerWidget {
  const _LatestReports({required this.reports});

  final AsyncValue<List<AscReport>> reports;

  static const _levels = {
    'low': ('Faible', Color(0xFF2F9E44)),
    'moderate': ('Modéré', Color(0xFFE6A400)),
    'high': ('Élevé', Color(0xFFD62828)),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (reports.hasError) {
      return AscCard(
        child: AscStatus(
          icon: LucideIcons.wifiOff,
          message: 'Liste indisponible',
          detail: 'Le service n\'a pas répondu.',
          onRetry: () => ref.invalidate(ascReportsProvider),
        ),
      );
    }
    final items = reports.value;
    if (items == null) {
      return const AscCard(
        child: AscStatus(
          icon: LucideIcons.refreshCw,
          message: 'Chargement…',
        ),
      );
    }
    if (items.isEmpty) {
      return const AscCard(
        child: AscStatus(
          icon: LucideIcons.clipboardList,
          message: 'Aucun signalement dans votre zone',
          detail: 'Les envois apparaîtront ici.',
        ),
      );
    }

    final syndromes = ref.watch(syndromesProvider).value ?? const [];
    final latest = items.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Column(
      children: [
        for (final report in latest.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ReportRow(
              report: report,
              syndrome: syndromes
                      .where((item) => item.id == report.syndromeId)
                      .map((item) => item.name)
                      .firstOrNull ??
                  'Syndrome',
              code: syndromes
                  .where((item) => item.id == report.syndromeId)
                  .map((item) => item.code)
                  .firstOrNull,
              level: _levels[report.vigilanceLevel],
            ),
          ),
      ],
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({
    required this.report,
    required this.syndrome,
    required this.code,
    required this.level,
  });

  final AscReport report;
  final String syndrome;
  final String? code;
  final (String, Color)? level;

  @override
  Widget build(BuildContext context) {
    final date = report.createdAt.toLocal();
    final figure = code == null ? null : SyndromeFigure.forCode(code!, 0);

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => AppRoutes.goAscReportDetail(context, report.id),
        behavior: HitTestBehavior.opaque,
        child: AscCard(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Row(
            children: [
              if (figure?.image != null)
                ClipOval(
                  child: Image.asset(
                    figure!.image!,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: VigieColors.chipNeutral,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    LucideIcons.activity,
                    size: 18,
                    color: VigieColors.slate,
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      syndrome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 14.5,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${date.day}/${date.month}/${date.year}'
                      '${report.status == null ? '' : ' · ${report.status}'}',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 12,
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
                    color: level!.$2.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    level!.$1,
                    style: vigieText(
                      family: VigieFonts.app,
                      size: 11.5,
                      weight: FontWeight.w800,
                      color: level!.$2,
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              const Icon(
                LucideIcons.chevronRight,
                size: 17,
                color: VigieColors.slateAlt,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// I. Informations sanitaires publiées pour la zone, en cartes illustrées.
class _ZoneMessages extends ConsumerWidget {
  const _ZoneMessages({required this.messages});

  final AsyncValue<List<PreventionMessage>> messages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (messages.hasError) {
      return AscCard(
        child: AscStatus(
          icon: LucideIcons.wifiOff,
          message: 'Messages indisponibles',
          detail: 'Vérifiez la connexion.',
          onRetry: () => ref.invalidate(zoneMessagesProvider),
        ),
      );
    }
    final items = messages.value;
    if (items == null) {
      return const AscCard(
        child: AscStatus(
          icon: LucideIcons.refreshCw,
          message: 'Chargement des messages…',
        ),
      );
    }
    if (items.isEmpty) {
      return const AscCard(
        child: AscStatus(
          icon: LucideIcons.info,
          message: 'Aucun message publié pour votre zone',
        ),
      );
    }

    final syndromes = ref.watch(syndromesProvider).value ?? const [];
    String? codeOf(String id) => syndromes
        .where((item) => item.id == id)
        .map((item) => item.code)
        .firstOrNull;

    // Hauteur fixe : les cartes défilent côte à côte, et le texte publié
    // par le service ne doit jamais être rogné.
    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) => _ZoneCard(
          message: items[index],
          code: codeOf(items[index].syndromeId),
          onTap: () => AppRoutes.goAscPrevention(context),
        ),
      ),
    );
  }
}

/// Illustration d'une carte d'information sanitaire : le sujet du message
/// publié d'abord (moustiquaire, mains, eau, vaccin), à défaut le dessin du
/// syndrome concerné. Les images sont celles fournies par l'équipe.
String? _zoneIllustration(PreventionMessage message, String? code) {
  final text = '${message.title} ${message.content}'.toLowerCase();
  // Mots entiers : « eau » ne doit pas se déclencher sur « beaucoup », ni
  // « mains » sur « demain ».
  const topics = <String, String>{
    'assets/images/illu_moustiquaire.jpg': 'moustiquaires?|moustiques?|'
        'paludisme',
    'assets/images/illu_mains.jpg': 'mains|savon|hygiène',
    'assets/images/illu_eau.jpg': 'eau|boire|boisson',
    'assets/images/illu_vaccin.jpg': 'vaccin|vaccins|vaccination|vacciner',
  };
  for (final topic in topics.entries) {
    if (RegExp('\\b(${topic.value})\\b').hasMatch(text)) return topic.key;
  }
  return code == null ? null : SyndromeFigure.forCode(code, 0).image;
}

class _ZoneCard extends StatelessWidget {
  const _ZoneCard({
    required this.message,
    required this.code,
    required this.onTap,
  });

  final PreventionMessage message;
  final String? code;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = _zoneIllustration(message, code);

    return Semantics(
      button: true,
      label: '${message.title}. ${message.content}',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 228,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: VigieColors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: VigieShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (image != null)
                    ClipOval(
                      child: Image.asset(
                        image,
                        width: 42,
                        height: 42,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: VigieColors.greenSurfaceSoft,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        LucideIcons.heart,
                        size: 19,
                        color: VigieColors.green,
                      ),
                    ),
                  const Spacer(),
                  if (message.isPriority)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: VigieColors.orangeSurfaceSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Priorité',
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 11,
                          weight: FontWeight.w800,
                          color: VigieColors.orangeText,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                message.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: vigieText(
                  family: VigieFonts.app,
                  size: 14.5,
                  weight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  message.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: vigieText(
                    family: VigieFonts.app,
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: VigieColors.slate,
                    height: 1.35,
                  ),
                ),
              ),
              Text(
                'Lire les conseils',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 12.5,
                  weight: FontWeight.w800,
                  color: VigieColors.green,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
