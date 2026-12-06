import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/core/demo/demo_repositories.dart';

import 'support/fakes.dart';

/// Le mode simulation doit permettre de parcourir toute l'application sans
/// aucun service Auth ni Surveillance.
void main() {
  setUpAll(loadVigieFonts);

  testWidgets('the whole journey works on demo data alone', (tester) async {
    useDesignViewport(tester, height: 2600);

    await tester.pumpWidget(
      ProviderScope(overrides: demoOverrides, child: const VigieApp()),
    );
    await settle(tester);

    // Planche 1 : les trois localités de la maquette.
    await tester.tap(find.text('Commencer'));
    await settle(tester);
    await tester.tap(find.text('Continuer comme citoyen'));
    await settle(tester);
    expect(find.text('Yamoussoukro'), findsOneWidget);
    expect(find.text('Korhogo'), findsOneWidget);
    expect(find.text('Gbêkê'), findsOneWidget);

    await tester.tap(find.text('Bouaké'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester);
    expect(find.text('Bonjour'), findsOneWidget);

    // Planche 3 : les quatre syndromes du référentiel.
    await tester.tap(find.text('Signaler maintenant'));
    await settle(tester);
    expect(find.text('Fièvre avec éruption'), findsOneWidget);
    expect(find.text('Diarrhée aiguë'), findsOneWidget);

    await tester.tap(find.text('Fièvre et toux'));
    await settle(tester);
    await tester.tap(find.text('Hier'));
    await settle(tester);
    await tester.tap(find.text('Adulte'));
    await settle(tester);
    await tester.tap(find.text('Une femme'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester);

    // Planche 4 : les questions de gravité du référentiel de démonstration.
    expect(
      find.text('La personne a-t-elle du mal à respirer ?'),
      findsOneWidget,
    );
    expect(
      find.text('A-t-elle eu des convulsions ou perdu connaissance ?'),
      findsOneWidget,
    );

    // Deux « oui » : la simulation reprend l'aperçu de la maquette, donc
    // niveau élevé.
    await tester.tap(find.text('Oui').at(0));
    await settle(tester);
    await tester.tap(find.text('Oui').at(1));
    await settle(tester);
    await tester.tap(find.text('Non').at(2));
    await settle(tester);
    await tester.tap(find.text('Voir mon conseil'));
    // L'analyse dure au moins 2,5 s avant le résultat.
    await settle(tester, frames: 70);

    // Écran de vigilance.
    expect(find.text('Vigilance'), findsOneWidget);
    expect(find.text('Élevée'), findsOneWidget);
    expect(find.text('Rendez-vous au centre de santé'), findsOneWidget);

    // Les règles s'ouvrent depuis la mention du diagnostic.
    await tester.tap(find.text('Cet outil ne pose pas de diagnostic'));
    await settle(tester, frames: 25);
    // La planche 7 a son propre bouton de retour.
    await tester.tap(find.bySemanticsLabel('Retour'));
    await settle(tester, frames: 25);

    // Retour à l'accueil par la barre de navigation, puis planche 6.
    await tester.tap(find.text('Accueil'));
    await settle(tester, frames: 25);
    await tester.tap(find.text('Prévention'));
    await settle(tester);
    expect(find.text('Toux et fièvre : couvrez votre bouche'), findsOneWidget);
    expect(find.text('ALERTE DANS VOTRE ZONE'), findsOneWidget);
    expect(find.text('Dormez sous moustiquaire'), findsOneWidget);

    // Planche 8 : la localité retenue et son district.
    await tester.tap(find.text('Paramètres'));
    await settle(tester);
    expect(find.text('Bouaké, Gbêkê'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
