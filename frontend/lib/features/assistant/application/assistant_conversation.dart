import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../citizen/application/citizen_session.dart';
import '../../prevention/data/prevention_models.dart';
import '../../prevention/data/prevention_repository.dart';
import 'assistant_engine.dart';

/// Un échange : la question posée, et ce que les documents validés
/// permettent — ou non — de répondre.
class AssistantTurn {
  const AssistantTurn({
    required this.question,
    required this.sources,
    required this.askedAt,
  });

  final String question;

  /// Messages publiés qui justifient la réponse. Vide quand aucune source
  /// ne permet de répondre.
  final List<PreventionMessage> sources;

  final DateTime askedAt;

  bool get answered => sources.isNotEmpty;
}

/// Documents validés disponibles : les messages de prévention publiés pour
/// la localité choisie. Rien d'autre n'alimente l'assistant.
final assistantCorpusProvider = FutureProvider<List<PreventionMessage>>((
  ref,
) async {
  final locality = ref.watch(selectedLocalityProvider);
  if (locality == null) return const <PreventionMessage>[];
  final page = await ref
      .watch(preventionRepositoryProvider)
      .getPublishedMessages(localityId: locality.id);
  return page.items;
}, retry: (_, _) => null);

/// La conversation reste en mémoire tant que l'application tourne : passer
/// sur un autre onglet puis revenir ne l'efface pas.
class AssistantConversation extends Notifier<List<AssistantTurn>> {
  @override
  List<AssistantTurn> build() => const [];

  /// Pose une question et cherche la réponse dans les documents validés.
  void ask(String question) {
    final cleaned = question.trim();
    if (cleaned.isEmpty) return;

    final corpus = ref.read(assistantCorpusProvider).value ?? const [];
    state = [
      ...state,
      AssistantTurn(
        question: cleaned,
        sources: AssistantEngine.search(cleaned, corpus),
        askedAt: DateTime.now(),
      ),
    ];
  }

  void clear() => state = const [];
}

final assistantConversationProvider =
    NotifierProvider<AssistantConversation, List<AssistantTurn>>(
      AssistantConversation.new,
    );
