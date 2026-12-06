import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/core/demo/demo_repositories.dart';
import 'package:vigie_ci_frontend/core/network/auth_token.dart';
import 'package:vigie_ci_frontend/core/router/app_router.dart';
import 'package:vigie_ci_frontend/features/asc/application/asc_session.dart';
import 'package:vigie_ci_frontend/features/asc/data/asc_repository.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality_repository.dart';
import 'package:vigie_ci_frontend/features/prevention/data/prevention_repository.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_models.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_repository.dart';

import 'support/fakes.dart';

void main() {
  setUpAll(loadVigieFonts);

  testWidgets('the space choice opens the ASC login and demo home', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1200);
    await tester.pumpWidget(
      ProviderScope(overrides: demoOverrides, child: const VigieApp()),
    );
    await settle(tester);

    await tester.tap(find.text('Commencer'));
    await settle(tester);
    expect(find.text('Bienvenue sur VIGIE CI'), findsOneWidget);

    await tester.tap(find.text('Agent de santé communautaire'));
    await settle(tester);
    await tester.tap(find.text('Se connecter'));
    await settle(tester);
    expect(find.text('Connexion Agent de Santé Communautaire'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), DemoAscAccount.username);
    await tester.enterText(fields.at(1), DemoAscAccount.password);
    await tester.tap(find.text('Se connecter'));
    await settle(tester, frames: 50);

    expect(find.textContaining('Bonjour'), findsOneWidget);
    expect(find.text('Nouveau signalement'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ASC login rejects missing credentials locally', (tester) async {
    useDesignViewport(tester);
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
    await tester.tap(find.text('Se connecter'));
    await settle(tester);

    expect(
      find.text(
        'Renseignez votre identifiant et votre mot de '
        'passe.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('wrong credentials keep the agent on the login screen', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1200);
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
    await tester.enterText(fields.at(0), 'inconnu');
    await tester.enterText(fields.at(1), 'mauvais');
    await tester.tap(find.text('Se connecter'));
    await settle(tester, frames: 40);

    expect(find.text('Identifiant ou mot de passe incorrect.'), findsOneWidget);
    expect(find.text('Connexion Agent de Santé Communautaire'), findsOneWidget);
    expect(find.textContaining('Bonjour'), findsNothing);
  });

  testWidgets('a professional report travels with the agent token', (
    tester,
  ) async {
    useDesignViewport(tester, height: 2600);
    final reports = FakeReportRepository(
      syndromes: demoSyndromes,
      rules: demoRules,
      result: const ReportResult(
        id: 'report-asc-1',
        vigilanceLevel: 'moderate',
        orientationMessage: 'Conduite à tenir du serveur.',
        disclaimer: 'Avis.',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        // Les dépôts simulés, sauf celui des signalements : on veut
        // observer ce qui est réellement envoyé.
        overrides: [
          localityRepositoryProvider.overrideWithValue(
            DemoLocalityRepository(),
          ),
          preventionRepositoryProvider.overrideWithValue(
            DemoPreventionRepository(),
          ),
          authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
          ascReportsRepositoryProvider.overrideWithValue(
            DemoAscReportsRepository(),
          ),
          reportRepositoryProvider.overrideWithValue(reports),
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

    await tester.tap(find.text('Nouveau signalement'));
    await settle(tester, frames: 30);
    await tester.tap(find.text('Fièvre et toux'));
    await settle(tester);
    await tester.tap(find.text('Hier'));
    await settle(tester);
    await tester.tap(find.text('Adulte'));
    await settle(tester);
    await tester.tap(find.text('Une femme'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester, frames: 30);
    await tester.tap(find.text('Non').at(0));
    await settle(tester);
    await tester.tap(find.text('Non').at(1));
    await settle(tester);
    await tester.tap(find.text('Non').at(2));
    await settle(tester);
    await tester.tap(find.text('Non').at(3));
    await settle(tester);
    await tester.tap(find.text('Voir mon conseil'));
    await settle(tester, frames: 50);

    // Le jeton professionnel accompagne l'envoi ; la source reste calculée
    // par le serveur, le client ne l'envoie pas.
    expect(reports.submittedAuthenticated, isTrue);
    expect(reports.submitted, isNotNull);
    expect(reports.submitted!.containsKey('source'), isFalse);
    expect(reports.submitted!.containsKey('reported_by'), isFalse);
  });

  testWidgets('the agent space keeps the agent inside it', (tester) async {
    useDesignViewport(tester, height: 1200);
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

    // La carte s'ouvre depuis l'espace agent…
    await tester.tap(find.text('Carte\nsanitaire'));
    await settle(tester, frames: 30);
    expect(find.text('Rechercher une ville'), findsOneWidget);
    // …et son retour ramène chez l'agent, pas chez le citoyen.
    await tester.tap(find.bySemanticsLabel('Retour à l\'accueil'));
    await settle(tester, frames: 30);
    expect(find.textContaining('Bonjour'), findsOneWidget);
    expect(
      find.text('Prenons soin de votre quartier, ensemble.'),
      findsNothing,
    );
  });

  testWidgets('an agent route without a session goes back to the login', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1000);
    await tester.pumpWidget(
      ProviderScope(overrides: demoOverrides, child: const VigieApp()),
    );
    await settle(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.text('Commencer')),
    );
    container.read(appRouterProvider).go(AppRoutes.ascHome);
    await settle(tester, frames: 30);

    expect(find.text('Connexion Agent de Santé Communautaire'), findsOneWidget);
    expect(find.textContaining('Bonjour'), findsNothing);
  });

  testWidgets('logging out returns to the space choice', (tester) async {
    useDesignViewport(tester, height: 1400);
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

    await tester.tap(find.bySemanticsLabel('Mon profil'));
    await settle(tester, frames: 30);
    await tester.tap(find.text('Se déconnecter'));
    await settle(tester, frames: 20);
    await tester.tap(find.text('Se déconnecter').last);
    await settle(tester, frames: 30);

    expect(find.text('Bienvenue sur VIGIE CI'), findsOneWidget);
  });

  test('a 401 during the session closes it', () async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
      ],
    );
    addTearDown(container.dispose);

    final opened = await container
        .read(ascSessionProvider.notifier)
        .login(
          username: DemoAscAccount.username,
          password: DemoAscAccount.password,
        );
    expect(opened, isTrue);
    expect(container.read(ascSessionProvider).connected, isTrue);

    // Ce que fait l'intercepteur quand le serveur répond 401.
    container.read(authTokenProvider.notifier).write(null);

    final session = container.read(ascSessionProvider);
    expect(session.connected, isFalse);
    expect(session.error, contains('expiré'));
  });
}
