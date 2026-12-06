import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vigie_ci_frontend/core/design/widgets.dart';

import 'support/fakes.dart';

/// Le bouton central dépasse de la barre : il ne doit être rogné sur aucune
/// largeur d'écran.
Future<void> _pumpNav(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 220);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFFEDF2F7),
        body: Center(
          child: RepaintBoundary(
            key: const ValueKey('cadre'),
            child: SizedBox(
              width: width,
              height: 200,
              child: Align(
                alignment: Alignment.bottomCenter,
                // Hauteur naturelle, comme dans l'écran où la barre suit un
                // contenu extensible.
                child: IntrinsicHeight(
                  child: VigieHomeNav(
                    onHome: () {},
                    onAssistant: () {},
                    onReport: () {},
                    onAlerts: () {},
                    onProfile: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await settle(tester);
}

void main() {
  setUpAll(loadVigieFonts);

  testWidgets('the raised report button is not clipped at 360 dp', (
    tester,
  ) async {
    await _pumpNav(tester, 360);
    // Le rond fait bien 56 et dépasse au-dessus de la barre.
    final button = tester.getRect(find.bySemanticsLabel('Signaler un cas'));
    final bar = tester.getRect(find.byType(VigieHomeNav));
    expect(button.height, 56);
    expect(button.top, lessThan(bar.top));
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(const ValueKey('cadre')),
      matchesGoldenFile('goldens/nav_button_360.png'),
    );
  });

  testWidgets('the raised report button is not clipped at 430 dp', (
    tester,
  ) async {
    await _pumpNav(tester, 430);
    // Le rond fait bien 56 et dépasse au-dessus de la barre.
    final button = tester.getRect(find.bySemanticsLabel('Signaler un cas'));
    final bar = tester.getRect(find.byType(VigieHomeNav));
    expect(button.height, 56);
    expect(button.top, lessThan(bar.top));
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(const ValueKey('cadre')),
      matchesGoldenFile('goldens/nav_button_430.png'),
    );
  });
}
