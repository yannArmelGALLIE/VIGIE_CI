import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/offline/local_store.dart';
import '../../../core/router/app_router.dart';
import '../../prevention/application/zone_messages.dart';
import '../../prevention/data/prevention_models.dart';
import '../application/assistant_conversation.dart';
import '../application/assistant_engine.dart';

/// Assistant anti-rumeurs du citoyen.
///
/// Il ne rédige aucune réponse : il retrouve les messages de prévention
/// **publiés par le service** et les cite tels quels, avec leur source et
/// leur date. Quand aucune source validée ne permet de répondre, il le dit
/// plutôt que de deviner.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _question = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _question.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _ask([String? preset]) {
    final text = preset ?? _question.text;
    if (text.trim().isEmpty) return;
    ref.read(assistantConversationProvider.notifier).ask(text);
    _question.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final turns = ref.watch(assistantConversationProvider);
    final corpus = ref.watch(assistantCorpusProvider);

    return Scaffold(
      backgroundColor: VigieColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  const VigieWordmark(fontSize: 19),
                  const Spacer(),
                  if (turns.isNotEmpty)
                    Semantics(
                      button: true,
                      child: GestureDetector(
                        onTap: () => ref
                            .read(assistantConversationProvider.notifier)
                            .clear(),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            'Recommencer',
                            style: vigieText(
                              family: VigieFonts.app,
                              size: 13.5,
                              weight: FontWeight.w700,
                              color: VigieColors.slate,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                children: [
                  const _Introduction(),
                  if (turns.isEmpty) ...[
                    const SizedBox(height: 16),
                    _Suggestions(corpus: corpus, onPick: _ask),
                  ],
                  for (final turn in turns) ...[
                    const SizedBox(height: 16),
                    _Question(text: turn.question),
                    const SizedBox(height: 10),
                    _Answer(turn: turn, onRumour: _reportRumour),
                  ],
                ],
              ),
            ),
            _Composer(
              controller: _question,
              onSend: _ask,
              enabled: corpus.hasValue,
            ),
            VigieHomeNav(
              current: VigieHomeTab.assistant,
              alerts: ref.watch(unreadCountProvider),
              onHome: () => AppRoutes.goCitizenHome(context),
              onAssistant: () {},
              onReport: () => AppRoutes.goReport(context),
              onAlerts: () => AppRoutes.goPrevention(context),
              onProfile: () => AppRoutes.goSettings(context),
            ),
          ],
        ),
      ),
    );
  }

  /// Une rumeur signalée est gardée sur l'appareil : le service ne les
  /// collecte pas encore, et on ne prétend pas le contraire.
  Future<void> _reportRumour(String question) async {
    final store = ref.read(localStoreProvider);
    final existing = await store.readList('rumours');
    await store.writeList('rumours', [
      ...existing,
      {'text': question, 'reported_at': DateTime.now().toIso8601String()},
    ]);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Rumeur notée sur cet appareil. Le service ne les collecte pas '
          'encore : parlez-en à votre agent de santé.',
          style: vigieText(
            family: VigieFonts.app,
            size: 13.5,
            weight: FontWeight.w600,
            color: VigieColors.white,
          ),
        ),
        duration: const Duration(seconds: 5),
      ),
    );
  }
}

class _Introduction extends StatelessWidget {
  const _Introduction();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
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
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: VigieColors.greenSurfaceSoft,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.messageCircle,
                size: 20,
                color: VigieColors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Assistant VIGIE CI',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 19,
                  weight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Posez une question sur la santé de votre zone. Je réponds '
          'uniquement à partir des messages publiés par le service de '
          'surveillance, et je cite toujours ma source.',
          style: vigieText(
            family: VigieFonts.app,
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

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.corpus, required this.onPick});

  final AsyncValue<List<PreventionMessage>> corpus;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    if (corpus.hasError) {
      return _Note(
        icon: LucideIcons.wifiOff,
        text: 'Les messages de prévention ne sont pas accessibles. '
            'L\'assistant ne peut répondre à rien tant qu\'ils manquent.',
      );
    }
    final items = corpus.value;
    if (items == null) {
      return const _Note(
        icon: LucideIcons.refreshCw,
        text: 'Chargement des messages publiés…',
      );
    }
    if (items.isEmpty) {
      return const _Note(
        icon: LucideIcons.info,
        text: 'Aucun message n\'est publié pour votre zone : l\'assistant '
            'n\'a pas encore de source sur laquelle s\'appuyer.',
      );
    }

    final titles = AssistantEngine.suggestions(items);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sujets publiés pour votre zone',
          style: vigieText(
            family: VigieFonts.app,
            size: 14.5,
            weight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        for (final title in titles)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              button: true,
              child: GestureDetector(
                onTap: () => onPick(title),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: VigieColors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: VigieColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.messageCircleQuestion,
                        size: 17,
                        color: VigieColors.green,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          title,
                          style: vigieText(
                            family: VigieFonts.app,
                            size: 14,
                            weight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: VigieColors.green,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(4),
        ),
      ),
      child: Text(
        text,
        style: vigieText(
          family: VigieFonts.app,
          size: 14.5,
          weight: FontWeight.w600,
          color: VigieColors.white,
          height: 1.35,
        ),
      ),
    ),
  );
}

class _Answer extends StatelessWidget {
  const _Answer({required this.turn, required this.onRumour});

  final AssistantTurn turn;
  final ValueChanged<String> onRumour;

  @override
  Widget build(BuildContext context) {
    if (!turn.answered) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: VigieColors.orangeSurfaceSoft,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Aucune source validée ne me permet de répondre à cette '
                'question.',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 14.5,
                  weight: FontWeight.w700,
                  color: VigieColors.orangeText,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Je préfère me taire plutôt que deviner. Si vous avez '
                'entendu cette information quelque part, signalez-la.',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 13.5,
                  weight: FontWeight.w500,
                  color: VigieColors.slate,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Semantics(
                button: true,
                child: GestureDetector(
                  onTap: () => onRumour(turn.question),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: VigieColors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.flag,
                          size: 15,
                          color: VigieColors.orangeText,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Signaler une rumeur',
                          style: vigieText(
                            family: VigieFonts.app,
                            size: 13.5,
                            weight: FontWeight.w800,
                            color: VigieColors.orangeText,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final source in turn.sources)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SourceCard(message: source),
          ),
      ],
    );
  }
}

/// Un message publié, cité mot pour mot, avec sa provenance.
class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.message});

  final PreventionMessage message;

  @override
  Widget build(BuildContext context) {
    final date = message.publishedAt.toLocal();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VigieColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: VigieShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  message.title,
                  style: vigieText(
                    family: VigieFonts.app,
                    size: 15,
                    weight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
              ),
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
          const SizedBox(height: 8),
          Text(
            message.content,
            style: vigieText(
              family: VigieFonts.app,
              size: 14,
              weight: FontWeight.w500,
              color: VigieColors.inkSoft,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                LucideIcons.badgeCheck,
                size: 14,
                color: VigieColors.green,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Message publié par le service · '
                  '${date.day}/${date.month}/${date.year}',
                  style: vigieText(
                    family: VigieFonts.app,
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: VigieColors.slateAlt,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: VigieColors.chipNeutral,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: VigieColors.slate),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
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
    ),
  );
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.onSend,
    required this.enabled,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
    child: Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: VigieColors.white,
              borderRadius: BorderRadius.circular(999),
              boxShadow: VigieShadows.chip,
            ),
            child: TextField(
              controller: controller,
              enabled: enabled,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              style: vigieText(
                family: VigieFonts.app,
                size: 14.5,
                weight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                hintText: 'Posez votre question',
                hintStyle: vigieText(
                  family: VigieFonts.app,
                  size: 14.5,
                  weight: FontWeight.w500,
                  color: VigieColors.slateAlt,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          label: 'Envoyer la question',
          child: GestureDetector(
            onTap: enabled ? onSend : null,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: enabled ? VigieColors.green : VigieColors.neutralSurface,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                LucideIcons.send,
                size: 19,
                color: enabled ? VigieColors.white : VigieColors.slateFaint,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
