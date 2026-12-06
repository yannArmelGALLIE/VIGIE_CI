import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/design/stroke_icon.dart';
import '../../../core/router/app_router.dart';
import '../../prevention/application/zone_messages.dart';
import '../../prevention/data/prevention_models.dart';
import '../../prevention/data/prevention_repository.dart';
import '../application/asc_session.dart';
import 'widgets/asc_chrome.dart';

class AscPreventionScreen extends ConsumerStatefulWidget {
  const AscPreventionScreen({super.key});

  @override
  ConsumerState<AscPreventionScreen> createState() =>
      _AscPreventionScreenState();
}

class _AscPreventionScreenState extends ConsumerState<AscPreventionScreen> {
  Future<PreventionMessagesPage>? _messages;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messages ??= _load();
  }

  Future<PreventionMessagesPage> _load() {
    final user = ref.read(ascSessionProvider).user;
    if (user?.localityId == null) {
      throw StateError('Localité ASC non disponible.');
    }
    return ref
        .read(preventionRepositoryProvider)
        .getPublishedMessages(localityId: user!.localityId!);
  }

  void _retry() => setState(() => _messages = _load());

  @override
  Widget build(BuildContext context) {
    // Ouvrir la liste vaut lecture : la cloche de l'accueil s'éteint.
    final published = ref.watch(zoneMessagesProvider).value;
    if (published != null && published.isNotEmpty) {
      // Après la construction : on ne touche pas à un état pendant qu'on
      // dessine.
      Future.microtask(
        () => ref
            .read(seenMessagesProvider.notifier)
            .markSeen(published.map((item) => item.id)),
      );
    }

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
                  semanticLabel: 'Retour à l\'accueil',
                  onPressed: () => AppRoutes.goAscHome(context),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Prévention',
                    style: vigieText(
                      family: VigieFonts.app,
                      size: 22,
                      weight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<PreventionMessagesPage>(
              future: _messages,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const AscStatus(
                    icon: LucideIcons.refreshCw,
                    message: 'Chargement des messages…',
                  );
                }
                if (snapshot.hasError) {
                  return AscStatus(
                    icon: LucideIcons.wifiOff,
                    message: 'Messages indisponibles',
                    detail: 'Le service n\'a pas répondu.',
                    onRetry: _retry,
                  );
                }
                final messages = snapshot.data?.items ?? const [];
                if (messages.isEmpty) {
                  return const AscStatus(
                    icon: LucideIcons.messageCircle,
                    message: 'Aucun message publié',
                    detail:
                        'Votre zone ne contient aucun message pour le moment.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  itemCount: messages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _MessageCard(message: messages[index]),
                );
              },
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message});

  final PreventionMessage message;

  @override
  Widget build(BuildContext context) {
    final date = message.publishedAt.toLocal();
    return AscCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.isPriority) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: VigieColors.orangeSurface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Alerte dans votre zone',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 12,
                  weight: FontWeight.w800,
                  color: VigieColors.orangeText,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            message.title,
            style: vigieText(
              family: VigieFonts.app,
              size: 16,
              weight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message.content,
            style: vigieText(
              family: VigieFonts.app,
              size: 14,
              weight: FontWeight.w500,
              color: VigieColors.slate,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Publié le ${date.day}/${date.month}/${date.year}',
            style: vigieText(
              family: VigieFonts.app,
              size: 12,
              weight: FontWeight.w600,
              color: VigieColors.slateAlt,
            ),
          ),
        ],
      ),
    );
  }
}
