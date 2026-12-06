import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality_repository.dart';
import 'package:vigie_ci_frontend/features/prevention/data/prevention_models.dart';
import 'package:vigie_ci_frontend/features/prevention/data/prevention_repository.dart';

import 'support/fakes.dart';

const _locality = Locality(
  id: 'locality-yamoussoukro',
  name: 'Yamoussoukro',
  districtId: 'district-1',
);

PreventionMessagesPage _page(List<PreventionMessage> items) =>
    PreventionMessagesPage(
      items: items,
      total: items.length,
      page: 1,
      pageSize: 20,
      totalPages: 1,
    );

Future<void> _openFeed(
  WidgetTester tester,
  PreventionRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localityRepositoryProvider.overrideWithValue(
          FakeLocalityRepository(localities: const [_locality]),
        ),
        preventionRepositoryProvider.overrideWithValue(repository),
      ],
      child: const VigieApp(),
    ),
  );
  await settle(tester);
  await tester.tap(find.text('Commencer'));
  await settle(tester);
  await tester.tap(find.text('Continuer comme citoyen'));
  await settle(tester);
  await tester.tap(find.text('Yamoussoukro'));
  await settle(tester);
  await tester.tap(find.text('Continuer'));
  await settle(tester);
  await tester.tap(find.text('Prévention'));
  await settle(tester);
}

void main() {
  setUpAll(loadVigieFonts);

  testWidgets('citizen sees published local messages and priority marker', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1200);

    final repository = FakePreventionRepository(
      pages: {
        1: _page([
          PreventionMessage(
            id: 'message-1',
            title: 'Prévention contre les maladies',
            content: 'Contenu fourni et validé par le service de santé.',
            syndromeId: 'syndrome-1',
            alertId: 'alert-1',
            sourceUrl: null,
            publishedAt: DateTime.now(),
            isPriority: true,
          ),
        ]),
      },
    );

    await _openFeed(tester, repository);

    // Le titre de la planche 6 et l'onglet « Prévention » de la barre basse.
    expect(find.text('Prévention'), findsNWidgets(2));
    expect(
      find.text('Messages validés par le district sanitaire'),
      findsOneWidget,
    );
    expect(find.text('ALERTE DANS VOTRE ZONE'), findsOneWidget);
    expect(find.text('Prévention contre les maladies'), findsOneWidget);
    expect(find.text('Publié aujourd\'hui'), findsOneWidget);
    expect(repository.requestedLocalityId, 'locality-yamoussoukro');
    // Deux lectures de la première page : la liste, et la pastille de la
    // cloche qui compte les messages non lus. Aucune page suivante n'est
    // demandée tant qu'on n'a pas fait défiler.
    expect(repository.requestedPages, everyElement(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty feed names the chosen locality', (tester) async {
    useDesignViewport(tester, height: 1200);

    await _openFeed(tester, FakePreventionRepository(pages: {1: _page([])}));

    expect(find.text('Aucun message pour Yamoussoukro'), findsOneWidget);
    expect(
      find.text(
        'Les messages publiés par le district sanitaire apparaîtront ici.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  test('prevention message parser rejects malformed priority values', () {
    expect(
      () => PreventionMessage.fromJson({
        'id': 'message-1',
        'title': 'Message',
        'content': 'Contenu publié.',
        'syndrome_id': 'syndrome-1',
        'alert_id': null,
        'source_url': null,
        'published_at': '2026-12-05T11:00:00Z',
        'is_priority': 'true',
      }),
      throwsFormatException,
    );
  });
}
