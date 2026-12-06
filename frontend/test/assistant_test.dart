import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/core/demo/demo_repositories.dart';
import 'package:vigie_ci_frontend/core/router/app_router.dart';
import 'package:vigie_ci_frontend/features/assistant/application/assistant_engine.dart';
import 'package:vigie_ci_frontend/features/prevention/data/prevention_models.dart';

import 'support/fakes.dart';

PreventionMessage _message({
  required String title,
  required String content,
  bool priority = false,
}) => PreventionMessage(
  id: title,
  title: title,
  content: content,
  syndromeId: 'syndrome-1',
  alertId: null,
  sourceUrl: null,
  publishedAt: DateTime(2026, 12, 1),
  isPriority: priority,
);

void main() {
  setUpAll(loadVigieFonts);

  final corpus = [
    _message(
      title: 'Dormez sous moustiquaire',
      content: 'Chaque nuit, pour toute la famille.',
      priority: true,
    ),
    _message(
      title: 'Toux et fièvre : couvrez votre bouche',
      content: 'Toussez dans le pli du coude. Aérez la maison.',
    ),
  ];

  group('moteur de recherche', () {
    test('retrouve le message qui répond, accents ignorés', () {
      final found = AssistantEngine.search('la fievre et la toux', corpus);

      expect(found, isNotEmpty);
      expect(found.first.title, 'Toux et fièvre : couvrez votre bouche');
    });

    test('ne répond rien quand aucune source ne correspond', () {
      expect(AssistantEngine.search('prix du carburant', corpus), isEmpty);
    });

    test('une question vide ou sans mot porteur ne cherche rien', () {
      expect(AssistantEngine.search('   ', corpus), isEmpty);
      expect(AssistantEngine.search('est-ce que', corpus), isEmpty);
    });

    test('le titre pèse plus lourd que le contenu', () {
      final found = AssistantEngine.search('moustiquaire maison', corpus);

      expect(found.first.title, 'Dormez sous moustiquaire');
    });

    test('les sujets proposés sont les titres publiés, prioritaires d\'abord', () {
      final titles = AssistantEngine.suggestions(corpus);

      expect(titles.first, 'Dormez sous moustiquaire');
      expect(titles.length, 2);
    });
  });

  testWidgets('l\'onglet Assistant ouvre un écran qui cite ses sources', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1600);
    await tester.pumpWidget(
      ProviderScope(overrides: demoOverrides, child: const VigieApp()),
    );
    await settle(tester);
    await tester.tap(find.text('Commencer'));
    await settle(tester);
    await tester.tap(find.text('Continuer comme citoyen'));
    await settle(tester);
    await tester.tap(find.text('Bouaké'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester, frames: 20);

    await tester.tap(find.text('Assistant'));
    await settle(tester, frames: 30);

    expect(find.text('Assistant VIGIE CI'), findsOneWidget);
    expect(find.text('Sujets publiés pour votre zone'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'moustiquaire');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester, frames: 30);

    // La réponse est le message publié, cité avec sa provenance.
    expect(find.textContaining('Message publié par le service'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sans source validée, l\'assistant refuse de répondre', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1600);
    await tester.pumpWidget(
      ProviderScope(overrides: demoOverrides, child: const VigieApp()),
    );
    await settle(tester);
    await tester.tap(find.text('Commencer'));
    await settle(tester);
    await tester.tap(find.text('Continuer comme citoyen'));
    await settle(tester);
    await tester.tap(find.text('Bouaké'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester, frames: 20);
    await tester.tap(find.text('Assistant'));
    await settle(tester, frames: 30);

    await tester.enterText(find.byType(TextField), 'prix du carburant');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester, frames: 30);

    expect(
      find.textContaining('Aucune source validée'),
      findsOneWidget,
    );
    expect(find.text('Signaler une rumeur'), findsOneWidget);
  });

  testWidgets('l\'assistant n\'existe pas dans l\'espace agent', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1600);
    await tester.pumpWidget(
      ProviderScope(overrides: demoOverrides, child: const VigieApp()),
    );
    await settle(tester);
    await tester.tap(find.text('Commencer'));
    await settle(tester);
    await tester.tap(find.text('Agent de santé communautaire'));
    await settle(tester);
    await tester.tap(find.text('Se connecter'));
    await settle(tester);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), DemoAscAccount.username);
    await tester.enterText(fields.at(1), DemoAscAccount.password);
    await tester.tap(find.text('Se connecter'));
    await settle(tester, frames: 50);

    expect(find.text('Assistant'), findsNothing);

    // Et l'URL de l'assistant ne s'ouvre pas pendant une session agent.
    final router = ProviderScope.containerOf(
      tester.element(find.byType(VigieApp)),
    ).read(appRouterProvider);
    router.go(AppRoutes.assistant);
    await settle(tester, frames: 30);

    expect(router.state.matchedLocation.startsWith('/asc'), isTrue);
  });
}
