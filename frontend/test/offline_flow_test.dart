import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/core/demo/demo_repositories.dart';
import 'package:vigie_ci_frontend/core/offline/local_store.dart';

import 'support/fakes.dart';

/// Parcours complet d'un agent qui perd le réseau pendant sa tournée.
void main() {
  setUpAll(loadVigieFonts);

  setUp(() {
    clearPendingReports();
    DemoReportRepository.simulateOffline = false;
    addTearDown(() {
      DemoReportRepository.simulateOffline = false;
      clearPendingReports();
    });
  });

  Future<void> signIn(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...demoOverrides,
          localStoreProvider.overrideWithValue(MemoryStore()),
        ],
        child: const VigieApp(),
      ),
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
  }

  /// Remplit les deux étapes du signalement et valide.
  Future<void> fillReport(WidgetTester tester) async {
    await tester.tap(find.text('Nouveau signalement'));
    await settle(tester, frames: 20);

    await tester.tap(find.text('Fièvre et toux'));
    await settle(tester);
    await tester.tap(find.text('Hier'));
    await settle(tester);
    await tester.tap(find.text('Adulte'));
    await settle(tester);
    await tester.tap(find.text('Une femme'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester, frames: 20);

    final questions = find.text('Non').evaluate().length;
    expect(questions, greaterThan(0), reason: 'le service pose des questions');
    for (var index = 0; index < questions; index++) {
      await tester.tap(find.text('Non').at(index));
      await settle(tester);
    }
    await tester.tap(find.text('Voir mon conseil'));
    await settle(tester, frames: 70);
  }

  testWidgets('hors ligne, le signalement est gardé sur l\'appareil', (
    tester,
  ) async {
    useDesignViewport(tester, height: 2600);
    await signIn(tester);

    DemoReportRepository.simulateOffline = true;
    await fillReport(tester);

    // ignore: avoid_print
    // Pas d'écran de vigilance : aucun niveau n'a été calculé par personne.
    expect(find.text('Enregistré sur cet appareil'), findsOneWidget);
    expect(find.textContaining('dès que le service répondra'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('l\'accueil annonce ce qui attend, et l\'envoie au retour', (
    tester,
  ) async {
    useDesignViewport(tester, height: 2600);
    await signIn(tester);

    DemoReportRepository.simulateOffline = true;
    await fillReport(tester);
    await tester.tap(find.text('Retour à l\'accueil'));
    await settle(tester, frames: 30);

    expect(
      find.textContaining('en attente d\'envoi'),
      findsWidgets,
      reason: 'le bandeau doit dire ce qui reste sur l\'appareil',
    );

    // Le réseau revient : l'agent force l'envoi.
    DemoReportRepository.simulateOffline = false;
    await tester.tap(find.text('Envoyer'));
    await settle(tester, frames: 40);

    expect(find.textContaining('en attente d\'envoi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('en ligne, rien ne passe par la file', (tester) async {
    useDesignViewport(tester, height: 2600);
    await signIn(tester);
    await fillReport(tester);

    expect(find.text('Enregistré sur cet appareil'), findsNothing);
    expect(find.textContaining('en attente d\'envoi'), findsNothing);
  });
}
