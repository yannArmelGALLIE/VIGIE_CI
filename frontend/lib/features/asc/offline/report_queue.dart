import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/api_error.dart';
import '../../../core/network/auth_token.dart';
import '../../../core/offline/local_store.dart';
import '../../reports/data/report_repository.dart';
import '../application/asc_session.dart';
import 'pending_report.dart';

const _fileName = 'pending_reports';

/// File d'attente des signalements saisis hors ligne.
///
/// Elle survit à la fermeture de l'application : tant qu'un signalement n'a
/// pas été **accepté par le serveur**, il reste sur l'appareil et n'est
/// jamais présenté comme transmis.
class ReportQueue extends AsyncNotifier<List<PendingReport>> {
  Timer? _timer;
  bool _flushing = false;

  @override
  Future<List<PendingReport>> build() async {
    ref.onDispose(() => _timer?.cancel());
    final rows = await ref.read(localStoreProvider).readList(_fileName);
    final items = rows
        .map(PendingReport.fromJson)
        .whereType<PendingReport>()
        .toList();
    // Minuteur armé s'il reste quelque chose : la première tentative, elle,
    // est déclenchée par l'application (démarrage, retour au premier plan,
    // connexion réussie), pour que la couche données ne parte pas toute
    // seule sur le réseau.
    Future.microtask(_schedule);
    return _prune(items);
  }

  List<PendingReport> get _items => state.value ?? const [];

  /// Les signalements encore à transmettre, du plus ancien au plus récent.
  List<PendingReport> get waiting =>
      _items.where((item) => item.isWaiting).toList(growable: false);

  Future<void> _save(List<PendingReport> items) async {
    state = AsyncData(items);
    await ref
        .read(localStoreProvider)
        .writeList(_fileName, items.map((item) => item.toJson()).toList());
    _schedule();
  }

  /// Les envois confirmés restent visibles un jour, le temps que l'agent
  /// voie la confirmation, puis disparaissent.
  static List<PendingReport> _prune(List<PendingReport> items) {
    final limit = DateTime.now().subtract(const Duration(days: 1));
    return items
        .where(
          (item) =>
              item.status != PendingStatus.synced ||
              (item.syncedAt ?? item.createdAt).isAfter(limit),
        )
        .toList();
  }

  /// Enregistre un signalement sur l'appareil et renvoie son identifiant
  /// local. Appelé quand l'envoi direct a échoué faute de réseau.
  Future<PendingReport> enqueue({
    required Map<String, dynamic> payload,
    required String ownerId,
    required String ownerUsername,
  }) async {
    final report = PendingReport(
      localId: const Uuid().v4(),
      createdAt: DateTime.now(),
      payload: payload,
      ownerId: ownerId,
      ownerUsername: ownerUsername,
      syndromeId: payload['syndrome_id'] is String
          ? payload['syndrome_id'] as String
          : null,
    );
    await _save([..._items, report]);
    return report;
  }

  /// Relance la transmission des signalements du compte connecté.
  ///
  /// Un seul passage à la fois, et un seul envoi par signalement : c'est la
  /// première protection contre les doublons.
  ///
  /// `force` ignore l'attente progressive : c'est ce qu'attend un agent qui
  /// touche « Envoyer » parce qu'il vient de retrouver du réseau.
  Future<void> flush({bool force = false}) async {
    if (_flushing) return;

    final user = ref.read(ascSessionProvider).user;
    final token = ref.read(authTokenProvider);
    // Sans session vérifiée par le serveur, rien ne part : les signalements
    // attendent, ils ne sont pas perdus.
    if (user == null || token == null || token.isEmpty) return;

    _flushing = true;
    try {
      final repository = ref.read(reportRepositoryProvider);
      final now = DateTime.now();

      for (final item in waiting) {
        // Chaque signalement ne part que sous le compte qui l'a saisi.
        if (item.ownerId != user.id) continue;
        if (!force && item.attempts > 0) {
          final last = item.syncedAt ?? item.createdAt;
          if (now.difference(last) < item.backoff) continue;
        }

        await _send(item, repository);
      }
    } finally {
      _flushing = false;
    }
  }

  Future<void> _send(PendingReport item, ReportRepository repository) async {
    await _replace(item.copyWith(status: PendingStatus.syncing));
    try {
      final result = await repository.submitPayload(
        item.payload,
        authenticated: true,
        // Clé d'idempotence : si le serveur l'honore, un renvoi après une
        // réponse perdue ne crée pas un deuxième signalement.
        idempotencyKey: item.localId,
      );
      await _replace(
        item.copyWith(
          status: PendingStatus.synced,
          serverId: result.id,
          syncedAt: DateTime.now(),
          clearError: true,
        ),
      );
    } on Object catch (error) {
      final status = ApiError.statusOf(error);
      // 4xx hors 408/429 : le serveur a compris et refuse. Réessayer ne
      // changerait rien, on demande une intervention.
      final definitive =
          status != null &&
          status >= 400 &&
          status < 500 &&
          status != 408 &&
          status != 429;
      await _replace(
        item.copyWith(
          status: definitive ? PendingStatus.failed : PendingStatus.pending,
          attempts: item.attempts + 1,
          lastError: ApiError.serverMessage(error) ??
              ApiError.submitFailure(error),
          syncedAt: DateTime.now(),
        ),
      );
    }
  }

  Future<void> _replace(PendingReport item) => _save([
    for (final current in _items)
      if (current.localId == item.localId) item else current,
  ]);

  /// Remet un envoi refusé dans la file, à la demande de l'agent.
  Future<void> retry(String localId) async {
    await _save([
      for (final item in _items)
        if (item.localId == localId)
          item.copyWith(
            status: PendingStatus.pending,
            attempts: 0,
            clearError: true,
          )
        else
          item,
    ]);
    await flush(force: true);
  }

  /// Abandonne un signalement que le serveur refuse définitivement.
  Future<void> discard(String localId) => _save([
    for (final item in _items)
      if (item.localId != localId) item,
  ]);

  /// Réveil régulier tant qu'il reste quelque chose à transmettre : c'est
  /// aussi ce qui fait office de détection du retour du réseau, chaque essai
  /// valant sondage. Le minuteur s'arrête dès que la file est vide, pour ne
  /// rien consommer inutilement.
  void _schedule() {
    final pending = waiting.isNotEmpty;
    if (!pending) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(flush()),
    );
  }
}

final reportQueueProvider =
    AsyncNotifierProvider<ReportQueue, List<PendingReport>>(ReportQueue.new);

/// Nombre de signalements encore sur l'appareil, pour les pastilles.
final pendingCountProvider = Provider<int>(
  (ref) =>
      ref
          .watch(reportQueueProvider)
          .value
          ?.where((item) => item.isWaiting)
          .length ??
      0,
);
