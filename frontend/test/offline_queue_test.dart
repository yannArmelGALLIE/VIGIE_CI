import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/core/offline/local_store.dart';
import 'package:vigie_ci_frontend/features/asc/application/asc_session.dart';
import 'package:vigie_ci_frontend/features/asc/data/asc_models.dart';
import 'package:vigie_ci_frontend/features/asc/offline/pending_report.dart';
import 'package:vigie_ci_frontend/features/asc/offline/report_queue.dart';
import 'package:vigie_ci_frontend/core/network/api_clients.dart';
import 'package:vigie_ci_frontend/core/network/auth_token.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_models.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_repository.dart';

const _payload = {
  'syndrome_id': 'syndrome-fever-cough',
  'locality_id': 'locality-bouake',
  'onset_date': '2026-12-05',
  'age_group': '5-14',
  'sex': 'female',
  'household_count': 2,
  'severity_answers': {'breathing_difficulty': true},
};

const _agent = AscUser(
  id: 'user-asc-1',
  username: 'asc_demo',
  role: 'asc',
  localityId: 'locality-bouake',
);

/// Dépôt d'envoi pilotable : on choisit ce que le serveur répond.
class _Repository extends ReportRepository {
  _Repository()
    : super(
        authClient: AuthApiClient(baseUrl: 'http://localhost/api/v1/'),
        surveillanceClient: SurveillanceApiClient(
          baseUrl: 'http://localhost/api/v1/',
        ),
      );

  /// Nombre d'envois réellement partis, clés d'idempotence comprises.
  final keys = <String>[];
  Object? failure;

  @override
  Future<ReportResult> submitPayload(
    Map<String, dynamic> payload, {
    bool authenticated = false,
    String? idempotencyKey,
  }) async {
    keys.add(idempotencyKey ?? '');
    final error = failure;
    if (error != null) throw error;
    return ReportResult(
      id: 'report-${keys.length}',
      vigilanceLevel: 'moderate',
      orientationMessage: 'Message du serveur.',
      disclaimer: 'Avis.',
    );
  }
}

/// Session déjà ouverte, comme après une connexion réussie.
class _OpenSession extends AscSession {
  @override
  AscSessionState build() => const AscSessionState(user: _agent);
}

void main() {
  late Directory directory;
  late _Repository repository;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('vigie_queue');
    repository = _Repository();
    addTearDown(() => directory.deleteSync(recursive: true));
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(
          LocalStore(() async => directory),
        ),
        reportRepositoryProvider.overrideWithValue(repository),
        ascSessionProvider.overrideWith(_OpenSession.new),
      ],
    );
    container.read(authTokenProvider.notifier).write('jeton-valide');
    addTearDown(container.dispose);
    return container;
  }

  Future<ReportQueue> openQueue(ProviderContainer container) async {
    await container.read(reportQueueProvider.future);
    return container.read(reportQueueProvider.notifier);
  }

  test('un signalement saisi hors ligne est gardé sur l\'appareil', () async {
    final container = makeContainer();
    final queue = await openQueue(container);

    final saved = await queue.enqueue(
      payload: _payload,
      ownerId: _agent.id,
      ownerUsername: _agent.username,
    );

    expect(saved.status, PendingStatus.pending);
    expect(container.read(pendingCountProvider), 1);
    // Rien n'est parti : le serveur n'a reçu aucun envoi.
    expect(repository.keys, isEmpty);
  });

  test('il survit à la fermeture et à la réouverture de l\'application', () async {
    final first = makeContainer();
    final queue = await openQueue(first);
    await queue.enqueue(
      payload: _payload,
      ownerId: _agent.id,
      ownerUsername: _agent.username,
    );
    first.dispose();

    // Nouvelle exécution : même dossier, même file.
    final second = makeContainer();
    final restored = await second.read(reportQueueProvider.future);

    expect(restored.length, 1);
    expect(restored.single.payload['syndrome_id'], 'syndrome-fever-cough');
    expect(restored.single.status, PendingStatus.pending);
  });

  test('au retour du réseau, il part et passe à « transmis »', () async {
    final container = makeContainer();
    final queue = await openQueue(container);
    await queue.enqueue(
      payload: _payload,
      ownerId: _agent.id,
      ownerUsername: _agent.username,
    );

    await queue.flush();

    final items = container.read(reportQueueProvider).value!;
    expect(items.single.status, PendingStatus.synced);
    expect(items.single.serverId, 'report-1');
    expect(container.read(pendingCountProvider), 0);
    expect(repository.keys.length, 1);
  });

  test('une clé d\'idempotence accompagne chaque envoi', () async {
    final container = makeContainer();
    final queue = await openQueue(container);
    final saved = await queue.enqueue(
      payload: _payload,
      ownerId: _agent.id,
      ownerUsername: _agent.username,
    );

    await queue.flush();

    expect(repository.keys.single, saved.localId);
  });

  test('deux passages de synchronisation n\'envoient pas deux fois', () async {
    final container = makeContainer();
    final queue = await openQueue(container);
    await queue.enqueue(
      payload: _payload,
      ownerId: _agent.id,
      ownerUsername: _agent.username,
    );

    await Future.wait([queue.flush(), queue.flush()]);
    await queue.flush();

    expect(repository.keys.length, 1);
  });

  test('une coupure pendant l\'envoi le remet en attente', () async {
    final container = makeContainer();
    final queue = await openQueue(container);
    await queue.enqueue(
      payload: _payload,
      ownerId: _agent.id,
      ownerUsername: _agent.username,
    );
    repository.failure = DioException.connectionError(
      requestOptions: RequestOptions(path: 'reports'),
      reason: 'coupure',
    );

    await queue.flush();

    final items = container.read(reportQueueProvider).value!;
    expect(items.single.status, PendingStatus.pending);
    expect(items.single.attempts, 1);
    expect(container.read(pendingCountProvider), 1);
  });

  test('un 503 garde le signalement et le renvoie plus tard', () async {
    final container = makeContainer();
    final queue = await openQueue(container);
    await queue.enqueue(
      payload: _payload,
      ownerId: _agent.id,
      ownerUsername: _agent.username,
    );
    // Le service est momentanément indisponible : rien n'a été inséré.
    repository.failure = DioException.badResponse(
      statusCode: 503,
      requestOptions: RequestOptions(path: 'reports'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: 'reports'),
        statusCode: 503,
        data: const {
          'error': {'code': 'SERVICE_UNAVAILABLE', 'message': 'Indisponible.'},
        },
      ),
    );

    await queue.flush();
    expect(
      container.read(reportQueueProvider).value!.single.status,
      PendingStatus.pending,
      reason: 'un 503 n\'est pas un refus de fond',
    );

    // Le service revient, l'agent touche « Envoyer » : le même signalement
    // part, une seule fois.
    repository.failure = null;
    await queue.flush(force: true);

    final items = container.read(reportQueueProvider).value!;
    expect(items.single.status, PendingStatus.synced);
    expect(repository.keys.length, 2, reason: 'un essai raté, un réussi');
    expect(repository.keys.toSet().length, 1, reason: 'même clé, pas de doublon');
  });

  test('un refus du serveur demande une intervention', () async {
    final container = makeContainer();
    final queue = await openQueue(container);
    await queue.enqueue(
      payload: _payload,
      ownerId: _agent.id,
      ownerUsername: _agent.username,
    );
    repository.failure = DioException.badResponse(
      statusCode: 422,
      requestOptions: RequestOptions(path: 'reports'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: 'reports'),
        statusCode: 422,
        data: const {
          'error': {'code': 'UNPROCESSABLE', 'message': 'Champ invalide.'},
        },
      ),
    );

    await queue.flush();

    final items = container.read(reportQueueProvider).value!;
    expect(items.single.status, PendingStatus.failed);
  });

  test('un signalement d\'un autre agent ne part pas sous ce compte', () async {
    final container = makeContainer();
    final queue = await openQueue(container);
    await queue.enqueue(
      payload: _payload,
      ownerId: 'user-asc-autre',
      ownerUsername: 'asc_collegue',
    );

    await queue.flush();

    expect(repository.keys, isEmpty);
    expect(
      container.read(reportQueueProvider).value!.single.status,
      PendingStatus.pending,
    );
  });

  test('sans session ouverte, rien ne part', () async {
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(
          LocalStore(() async => directory),
        ),
        reportRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    await container.read(reportQueueProvider.future);
    final queue = container.read(reportQueueProvider.notifier);
    await queue.enqueue(
      payload: _payload,
      ownerId: _agent.id,
      ownerUsername: _agent.username,
    );
    await queue.flush();

    expect(repository.keys, isEmpty);
  });

  test('une transmission interrompue repart en attente au redémarrage', () async {
    final first = makeContainer();
    final queue = await openQueue(first);
    repository.failure = DioException.connectionError(
      requestOptions: RequestOptions(path: 'reports'),
      reason: 'coupure',
    );
    await queue.enqueue(
      payload: _payload,
      ownerId: _agent.id,
      ownerUsername: _agent.username,
    );
    await queue.flush();
    first.dispose();

    final second = makeContainer();
    final restored = await second.read(reportQueueProvider.future);

    expect(restored.single.status, PendingStatus.pending);
  });

  test('plusieurs signalements partent chacun une fois', () async {
    final container = makeContainer();
    final queue = await openQueue(container);
    for (var index = 0; index < 3; index++) {
      await queue.enqueue(
        payload: _payload,
        ownerId: _agent.id,
        ownerUsername: _agent.username,
      );
    }

    await queue.flush();

    expect(repository.keys.length, 3);
    expect(repository.keys.toSet().length, 3);
    expect(container.read(pendingCountProvider), 0);
  });
}
