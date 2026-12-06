import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Image, TextField;
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/core/demo/demo_repositories.dart';
import 'package:vigie_ci_frontend/features/map/data/map_models.dart';
import 'package:vigie_ci_frontend/features/map/data/map_repository.dart';

import 'support/fakes.dart';

void main() {
  setUpAll(loadVigieFonts);

  Future<void> connecter(WidgetTester tester, List<Object> extra) async {
    useDesignViewport(tester, height: 1400);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...demoOverrides, ...extra.cast()],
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
    final champs = find.byType(TextField);
    await tester.enterText(champs.at(0), DemoAscAccount.username);
    await tester.enterText(champs.at(1), DemoAscAccount.password);
    await tester.tap(find.text('Se connecter'));
    await settle(tester, frames: 50);
  }

  testWidgets('sans niveau publié, la carte de zone garde son cœur', (
    tester,
  ) async {
    // Aucun niveau publié : c'est l'état du serveur aujourd'hui.
    await connecter(tester, [
      mapLocalitiesProvider.overrideWith(
        (ref) async => const <MapLocalityHealth>[],
      ),
    ]);

    // Le bandeau reste, avec son illustration.
    expect(find.text('VIGILANCE DE LA ZONE'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            '${w.image}'.contains('gravite_coeur'),
      ),
      findsWidgets,
      reason: 'le cœur doit rester affiché même sans donnée',
    );

    // Et il dit clairement qu'il n'y a rien.
    expect(find.text('Pas d\'information'), findsOneWidget);
    expect(
      find.textContaining('ne publie pas encore de niveau'),
      findsOneWidget,
    );
  });

  testWidgets('avec un niveau publié, il est affiché', (tester) async {
    await connecter(tester, const []);

    expect(find.text('VIGILANCE DE LA ZONE'), findsOneWidget);
    expect(find.text('Pas d\'information'), findsNothing);
    expect(find.text('Modéré'), findsWidgets);
  });
}
