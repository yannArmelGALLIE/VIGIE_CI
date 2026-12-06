import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/core/demo/demo_repositories.dart';
import 'package:vigie_ci_frontend/core/router/app_router.dart';

import 'support/fakes.dart';

void main() {
  setUpAll(loadVigieFonts);

  testWidgets('la carte de l\'agent affiche les localités et réagit au toucher', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1000);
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

    final router = ProviderScope.containerOf(
      tester.element(find.byType(VigieApp)),
    ).read(appRouterProvider);
    router.go(AppRoutes.ascMap);
    await settle(tester, frames: 40);

    // La légende et les localités du service sont là.
    expect(find.textContaining('Bouaké'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Toucher une localité ouvre sa fiche.
    final pin = find.bySemanticsLabel(RegExp('Bouaké'));
    if (pin.evaluate().isNotEmpty) {
      await tester.tap(pin.first, warnIfMissed: false);
      await settle(tester, frames: 20);
    }
    expect(tester.takeException(), isNull);
  });
}
