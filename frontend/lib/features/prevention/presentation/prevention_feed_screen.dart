import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/stroke_icon.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/router/app_router.dart';
import '../application/zone_messages.dart';
import '../../citizen/application/citizen_session.dart';
import '../../reports/data/report_models.dart';
import '../../reports/data/report_repository.dart';
import '../data/prevention_models.dart';
import '../data/prevention_repository.dart';

/// Planche 6 — « Fil de prévention ».
class PreventionFeedScreen extends ConsumerStatefulWidget {
  const PreventionFeedScreen({super.key});

  @override
  ConsumerState<PreventionFeedScreen> createState() =>
      _PreventionFeedScreenState();
}

class _PreventionFeedScreenState extends ConsumerState<PreventionFeedScreen> {
  final _scrollController = ScrollController();
  final _messages = <PreventionMessage>[];

  int _page = 0;
  int _totalPages = 1;
  bool _loading = false;
  bool _failed = false;
  bool _invalid = false;
  bool _firstLoadDone = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMore());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 160) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    final locality = ref.read(selectedLocalityProvider);
    if (locality == null || _loading || _page >= _totalPages) return;

    setState(() {
      _loading = true;
      _failed = false;
      _invalid = false;
    });

    try {
      final page = await ref
          .read(preventionRepositoryProvider)
          .getPublishedMessages(localityId: locality.id, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _messages.addAll(page.items);
        _page = page.page;
        _totalPages = page.totalPages;
        _loading = false;
        _firstLoadDone = true;
      });
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _invalid = true;
        _firstLoadDone = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
        _firstLoadDone = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Ouvrir la liste vaut lecture : la cloche s'éteint.
    // Ouvrir la liste vaut lecture : la cloche s'éteint. On se sert des
    // messages déjà chargés par l'écran, sans redemander la page au service.
    if (_messages.isNotEmpty) {
      Future.microtask(
        () => ref
            .read(seenMessagesProvider.notifier)
            .markSeen(_messages.map((item) => item.id)),
      );
    }

    final locality = ref.watch(selectedLocalityProvider);
    if (locality == null) return const SizedBox.shrink();

    final syndromes = ref.watch(syndromesProvider).value;
    final names = <String, String>{
      for (final syndrome in syndromes ?? const <Syndrome>[])
        syndrome.id: syndrome.name,
    };
    final broken = (_failed || _invalid) && _messages.isEmpty;

    return Scaffold(
      backgroundColor: VigieColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(
                top: 22,
                left: 20,
                right: 20,
                bottom: 14,
              ),
              decoration: const BoxDecoration(
                color: VigieColors.white,
                border: Border(bottom: BorderSide(color: VigieColors.border)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  VigieRoundButton(
                    paths: VigiePaths.chevronLeft,
                    semanticLabel: 'Retour à l\'accueil',
                    onPressed: () => AppRoutes.goCitizenHome(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Prévention',
                          style: vigieText(
                            family: VigieFonts.montserrat,
                            size: 22,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Messages validés par le district sanitaire',
                          style: vigieText(
                            family: VigieFonts.montserrat,
                            size: 13,
                            weight: FontWeight.w500,
                            color: VigieColors.slate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Semantics(
                    button: true,
                    label: 'Changer de localité',
                    child: GestureDetector(
                      onTap: () => AppRoutes.goLocality(context),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: VigieColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: VigieColors.borderMid),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const StrokeIcon(
                              VigiePaths.mapPinSimple,
                              size: 16,
                              color: VigieColors.green,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              locality.name,
                              style: vigieText(
                                family: VigieFonts.montserrat,
                                size: 13,
                                weight: FontWeight.w700,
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
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_failed && _messages.isNotEmpty) ...[
                      const _OfflineBanner(),
                      const SizedBox(height: 12),
                    ],
                    if (broken)
                      _FeedStatus(
                        message: _invalid
                            ? 'Les messages reçus du service sont invalides.'
                            : 'Impossible de charger les messages. '
                                  'Réessayez.',
                        onRetry: _loadMore,
                      )
                    else if (_messages.isEmpty && _firstLoadDone)
                      _EmptyState(locality: locality.name)
                    else
                      for (final message in _messages) ...[
                        _MessageArticle(
                          message: message,
                          syndromeName: names[message.syndromeId],
                        ),
                        const SizedBox(height: 12),
                      ],
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: VigieColors.greenAccent,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            VigieBottomNav(
              current: VigieTab.prevention,
              onSelect: (tab) => AppRoutes.goTab(context, tab),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: VigieColors.neutralSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VigieColors.neutralBorder),
      ),
      child: Row(
        children: [
          const StrokeIcon(
            VigiePaths.wifiOff,
            size: 18,
            color: VigieColors.slate,
            strokeWidth: 2.2,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Hors connexion · messages du dernier chargement',
              style: vigieText(
                family: VigieFonts.montserrat,
                size: 13,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.locality});

  final String locality;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 64),
    child: Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: VigieColors.greenSurface,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const StrokeIcon(
            VigiePaths.bellAlt,
            size: 34,
            color: VigieColors.green,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Aucun message pour $locality',
          textAlign: TextAlign.center,
          style: vigieText(
            family: VigieFonts.montserrat,
            size: 17,
            weight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Les messages publiés par le district sanitaire apparaîtront ici.',
          textAlign: TextAlign.center,
          style: vigieText(
            family: VigieFonts.montserrat,
            size: 14,
            weight: FontWeight.w500,
            color: VigieColors.slate,
            height: 1.45,
          ),
        ),
      ],
    ),
  );
}

class _MessageArticle extends StatelessWidget {
  const _MessageArticle({required this.message, required this.syndromeName});

  final PreventionMessage message;
  final String? syndromeName;

  String get _meta {
    final published = message.publishedAt.toLocal();
    final today = DateTime.now();
    final days = DateTime(today.year, today.month, today.day)
        .difference(DateTime(published.year, published.month, published.day))
        .inDays;
    final when = days <= 0
        ? 'Publié aujourd\'hui'
        : 'Publié il y a $days jour${days > 1 ? 's' : ''}';
    return syndromeName == null ? when : '$syndromeName · $when';
  }

  @override
  Widget build(BuildContext context) {
    final priority = message.isPriority;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VigieColors.white,
        borderRadius: BorderRadius.circular(priority ? 20 : 18),
        border: Border.all(
          color: priority ? VigieColors.orange : VigieColors.border,
          width: priority ? 2 : 1,
        ),
        boxShadow: priority ? VigieShadows.priority : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (priority) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: VigieColors.orange,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const StrokeIcon(
                    VigiePaths.alertTriangle,
                    size: 14,
                    color: VigieColors.white,
                    strokeWidth: 2.6,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'ALERTE DANS VOTRE ZONE',
                    style: vigieText(
                      family: VigieFonts.montserrat,
                      size: 12,
                      weight: FontWeight.w800,
                      color: VigieColors.white,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            message.title,
            style: vigieText(
              family: VigieFonts.montserrat,
              size: priority ? 18 : 16,
              weight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          SizedBox(height: priority ? 10 : 8),
          Text(
            message.content,
            style: vigieText(
              family: VigieFonts.montserrat,
              size: priority ? 15 : 14,
              weight: FontWeight.w500,
              color: VigieColors.inkSoft,
              height: 1.5,
            ),
          ),
          SizedBox(height: priority ? 10 : 8),
          Text(
            _meta,
            style: vigieText(
              family: VigieFonts.montserrat,
              size: 12,
              weight: FontWeight.w600,
              color: VigieColors.slate,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedStatus extends StatelessWidget {
  const _FeedStatus({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: VigieColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: vigieText(
            family: VigieFonts.montserrat,
            size: 14,
            weight: FontWeight.w600,
            color: VigieColors.inkSoft,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onRetry,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: VigieColors.greenSurfaceSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Réessayer',
              style: vigieText(
                family: VigieFonts.montserrat,
                size: 14,
                weight: FontWeight.w800,
                color: VigieColors.green,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
