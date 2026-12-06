import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/core/demo/demo_repositories.dart';
import 'package:vigie_ci_frontend/core/router/app_router.dart';

import 'support/fakes.dart';

/// Les deux espaces sont étanches : aucun écran, aucun lien, aucune URL de
/// l'un ne doit mener à l'autre.
void main() {
  setUpAll(loadVigieFonts);

  Future<void> signInAsAgent(WidgetTester tester) async {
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
  }

  testWidgets('la carte de localité du formulaire agent n\'est pas un lien', (
    tester,
  ) async {
    useDesignViewport(tester, height: 2600);
    await signInAsAgent(tester);

    await tester.tap(find.text('Nouveau signalement'));
    await settle(tester, frames: 20);

    // La zone vient du compte : elle est affichée, pas modifiable.
    expect(find.text('Votre zone d\'affectation'), findsOneWidget);
    expect(find.text('Touchez pour changer de localité'), findsNothing);
    expect(find.text('Imposée'), findsOneWidget);
    expect(find.text('Modifier'), findsNothing);

    // Et toucher la carte ne déplace nulle part.
    await tester.tap(find.text('Votre zone d\'affectation'));
    await settle(tester, frames: 20);
    expect(find.text('Choisissez votre localité'), findsNothing);
  });

  testWidgets('aucune URL citoyenne ne répond pendant une session agent', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1800);
    await signInAsAgent(tester);

    final router = ProviderScope.containerOf(
      tester.element(find.byType(VigieApp)),
    ).read(appRouterProvider);

    for (final route in [
      AppRoutes.citizenHome,
      AppRoutes.reportForm,
      AppRoutes.citizenMap,
      AppRoutes.preventionFeed,
      AppRoutes.settings,
      AppRoutes.rules,
      AppRoutes.localitySelection,
    ]) {
      router.go(route);
      await settle(tester, frames: 30);

      expect(
        router.state.matchedLocation.startsWith('/asc'),
        isTrue,
        reason: '$route ne doit pas ouvrir l\'espace citoyen',
      );
    }
  });

  testWidgets('le citoyen ne peut pas entrer dans l\'espace agent', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1800);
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

    final router = ProviderScope.containerOf(
      tester.element(find.byType(VigieApp)),
    ).read(appRouterProvider);

    for (final route in [
      AppRoutes.ascHome,
      AppRoutes.ascReports,
      AppRoutes.ascMap,
      AppRoutes.ascProfile,
    ]) {
      router.go(route);
      await settle(tester, frames: 30);

      expect(
        router.state.matchedLocation,
        AppRoutes.ascLogin,
        reason: '$route doit renvoyer à la connexion agent',
      );
    }
  });
}
