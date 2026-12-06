import 'package:material_ui/material_ui.dart' show MediaQuery, Size, TextField;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/app/mobile_preview_shell.dart';
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality_repository.dart';

import 'support/fakes.dart';

void main() {
  setUpAll(loadVigieFonts);

  testWidgets('citizen picks a locality after the splash', (tester) async {
    useDesignViewport(tester, height: 1200);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localityRepositoryProvider.overrideWithValue(
            FakeLocalityRepository(
              localities: const [
                Locality(
                  id: 'locality-bouake',
                  name: 'Bouaké',
                  districtId: 'district-1',
                ),
                Locality(
                  id: 'locality-korhogo',
                  name: 'Korhogo',
                  districtId: 'district-2',
                ),
              ],
            ),
          ),
        ],
        child: const VigieApp(),
      ),
    );
    await settle(tester);

    await tester.tap(find.text('Commencer'));
    await settle(tester);
    await tester.tap(find.text('Continuer comme citoyen'));
    await settle(tester);

    expect(find.text('Où habitez-vous ?'), findsOneWidget);
    expect(find.text('Bouaké'), findsOneWidget);
    expect(find.text('Gbêkê'), findsOneWidget);

    // La recherche de la planche 1 filtre la liste.
    await tester.enterText(find.byType(TextField), 'kor');
    await settle(tester);
    expect(find.text('Bouaké'), findsNothing);
    expect(find.text('Korhogo'), findsOneWidget);

    await tester.tap(find.text('Korhogo'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester);

    expect(find.text('Bonjour'), findsOneWidget);
    expect(find.text('Korhogo'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('locality loading errors can be retried', (tester) async {
    useDesignViewport(tester);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localityRepositoryProvider.overrideWithValue(
            FakeLocalityRepository(
              localities: const [
                Locality(
                  id: 'locality-daloa',
                  name: 'Daloa',
                  districtId: 'district-2',
                ),
              ],
              failFirstRequest: true,
            ),
          ),
        ],
        child: const VigieApp(),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Commencer'));
    await settle(tester);
    await tester.tap(find.text('Continuer comme citoyen'));
    await settle(tester);

    expect(find.textContaining('données des localités reçues'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await settle(tester);
    expect(find.text('Daloa'), findsOneWidget);
  });

  testWidgets('a window wider than a phone gets the phone-sized frame', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localityRepositoryProvider.overrideWithValue(
            FakeLocalityRepository(localities: const []),
          ),
        ],
        child: const VigieApp(),
      ),
    );
    await settle(tester);

    // L'écran est rendu comme sur un téléphone, pas étiré sur 1200.
    final media = MediaQuery.of(tester.element(find.text('Commencer')));
    expect(media.size.width, MobilePreviewShell.phoneWidth);
    expect(find.byType(MobilePreviewShell), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('locality parser rejects malformed API data', () {
    expect(() => Locality.fromJson({'name': 'Bouaké'}), throwsFormatException);
  });
}
