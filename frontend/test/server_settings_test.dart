import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vigie_ci_frontend/core/config/app_environment.dart';
import 'package:vigie_ci_frontend/core/config/server_settings_card.dart';

import 'support/fakes.dart';

void main() {
  setUpAll(loadVigieFonts);

  setUp(() {
    final initial = appEnvironment.value;
    addTearDown(() => appEnvironment.value = initial);
  });

  Future<void> pump(WidgetTester tester) async {
    useDesignViewport(tester, height: 900);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: ServerSettingsCard(),
          ),
        ),
        debugShowCheckedModeBanner: false,
      ),
    );
    await settle(tester);
  }

  testWidgets('la démonstration est le mode de départ, sans adresses', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Démonstration'), findsOneWidget);
    expect(find.text('Auth'), findsNothing);
    expect(find.text('Surveillance'), findsNothing);
  });

  testWidgets('choisir les services réels ouvre les deux adresses', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Services réels'));
    await settle(tester);

    expect(find.text('Auth'), findsOneWidget);
    expect(find.text('Surveillance'), findsOneWidget);
    expect(find.text('Tester la connexion'), findsOneWidget);
  });

  testWidgets('la bascule n\'a lieu qu\'au moment de l\'appliquer', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Services réels'));
    await settle(tester);

    // Rien n'a encore changé : l'environnement reste celui du démarrage.
    expect(appEnvironment.value.demo, isTrue);

    await tester.enterText(
      find.byType(TextField).first,
      'http://10.0.0.5:8001/api/v1',
    );
    await settle(tester);
    await tester.tap(find.text('Se brancher sur les services'));
    await settle(tester);

    expect(appEnvironment.value.demo, isFalse);
    expect(appEnvironment.value.authBaseUrl, 'http://10.0.0.5:8001/api/v1');
  });
}
