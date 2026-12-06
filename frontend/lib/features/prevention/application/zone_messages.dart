import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/offline/local_store.dart';
import '../../asc/application/asc_session.dart';
import '../../citizen/application/citizen_session.dart';
import '../data/prevention_models.dart';
import '../data/prevention_repository.dart';

const _seenFile = 'seen_messages';

/// Messages publiés pour la zone affichée, quel que soit l'espace.
///
/// Un seul point de lecture : la cloche, l'écran de prévention et
/// l'assistant montrent donc toujours la même chose.
final zoneMessagesProvider = FutureProvider<List<PreventionMessage>>((
  ref,
) async {
  // La localité du citoyen, ou celle de rattachement de l'agent.
  final locality =
      ref.watch(selectedLocalityProvider)?.id ??
      ref.watch(ascSessionProvider).user?.localityId;
  if (locality == null) return const <PreventionMessage>[];

  final page = await ref
      .watch(preventionRepositoryProvider)
      .getPublishedMessages(localityId: locality);
  return page.items;
}, retry: (_, _) => null);

/// Messages déjà vus, retenus d'une ouverture à l'autre.
///
/// Sans cela, la pastille de la cloche reviendrait à chaque démarrage et
/// ne voudrait plus rien dire.
class SeenMessages extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    Future.microtask(_restore);
    return const {};
  }

  Future<void> _restore() async {
    final stored = await ref.read(localStoreProvider).readObject(_seenFile);
    final ids = stored?['ids'];
    if (ids is! List) return;
    state = ids.whereType<String>().toSet();
  }

  /// Marque comme lus les messages affichés à l'écran.
  Future<void> markSeen(Iterable<String> ids) async {
    final merged = {...state, ...ids};
    if (merged.length == state.length) return;
    state = merged;
    await ref.read(localStoreProvider).writeObject(_seenFile, {
      'ids': merged.toList(),
    });
  }
}

final seenMessagesProvider = NotifierProvider<SeenMessages, Set<String>>(
  SeenMessages.new,
);

/// Messages arrivés depuis la dernière consultation.
final unreadMessagesProvider = Provider<List<PreventionMessage>>((ref) {
  final messages = ref.watch(zoneMessagesProvider).value ?? const [];
  final seen = ref.watch(seenMessagesProvider);
  return messages
      .where((message) => !seen.contains(message.id))
      .toList(growable: false);
});

/// Nombre de nouveaux messages, pour la pastille de la cloche.
final unreadCountProvider = Provider<int>(
  (ref) => ref.watch(unreadMessagesProvider).length,
);

/// Relecture régulière tant que l'application est au premier plan : un
/// message publié pendant qu'on s'en sert finit par apparaître sans qu'on
/// ait à recharger quoi que ce soit.
class MessagePoller {
  MessagePoller(this._ref);

  final Ref _ref;
  Timer? _timer;

  static const interval = Duration(seconds: 60);

  void start() {
    _timer ??= Timer.periodic(interval, (_) => refresh());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Relit tout de suite : au retour au premier plan, ou à la demande.
  void refresh() => _ref.invalidate(zoneMessagesProvider);
}

final messagePollerProvider = Provider<MessagePoller>((ref) {
  final poller = MessagePoller(ref);
  ref.onDispose(poller.stop);
  return poller;
});
