import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/core/demo/demo_repositories.dart';
import 'package:vigie_ci_frontend/core/text/search_text.dart';

import 'support/fakes.dart';

void main() {
  setUpAll(loadVigieFonts);

  test('la normalisation enlève accents, casse et ponctuation', () {
    expect(normalizeForSearch('Bouaké'), 'bouake');
    expect(normalizeForSearch('Gbêkê'), 'gbeke');
    expect(normalizeForSearch('  SAN-PÉDRO '), 'san pedro');
  });

  Future<void> openPicker(WidgetTester tester) async {
    useDesignViewport(tester, height: 1000);
    await tester.pumpWidget(
      ProviderScope(overrides: demoOverrides, child: const VigieApp()),
    );
    await settle(tester);
    await tester.tap(find.text('Commencer'));
    await settle(tester);
    await tester.tap(find.text('Continuer comme citoyen'));
    await settle(tester, frames: 20);
  }

  testWidgets('chercher sans accent trouve la ville accentuée', (
    tester,
  ) async {
    await openPicker(tester);
    expect(find.text('Bouaké'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'bouake');
    await settle(tester, frames: 10);

    expect(find.text('Bouaké'), findsOneWidget);
    expect(find.text('Korhogo'), findsNothing);
  });

  testWidgets('chercher par région remonte ses villes', (tester) async {
    await openPicker(tester);

    await tester.enterText(find.byType(TextField), 'gbeke');
    await settle(tester, frames: 10);

    expect(find.text('Bouaké'), findsOneWidget);
  });

  testWidgets('une recherche sans résultat le dit', (tester) async {
    await openPicker(tester);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await settle(tester, frames: 10);

    expect(find.textContaining('Aucune localité ne correspond'), findsOneWidget);
  });
}
