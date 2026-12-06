import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality_repository.dart';
import 'package:vigie_ci_frontend/features/prevention/data/prevention_models.dart';
import 'package:vigie_ci_frontend/features/prevention/data/prevention_repository.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_models.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_repository.dart';

import 'support/fakes.dart';

const _locality = Locality(
  id: 'locality-bouake',
  name: 'Bouaké',
  districtId: 'district-1',
);

const _rules = OrientationRules(
  questions: demoSeverityQuestions,
  levels: [
    OrientationLevel(
      code: 'low',
      label: 'Faible',
      message: 'Surveillez les signes à la maison.',
    ),
    OrientationLevel(
      code: 'moderate',
      label: 'Modéré',
      message: 'Consultez un agent de santé aujourd\'hui.',
    ),
    OrientationLevel(
      code: 'high',
      label: 'Élevé',
      message: 'Allez tout de suite au centre de santé.',
    ),
  ],
  rules: [
    OrientationRule(
      priority: 1,
      description: 'Aucun signe de gravité.',
      level: 'low',
    ),
    OrientationRule(
      priority: 1,
      description: 'Un signe de gravité.',
      level: 'moderate',
    ),
    OrientationRule(
      priority: 1,
      description: 'Deux signes de gravité ou plus.',
      level: 'high',
    ),
  ],
  version: 'v1.0',
);

void main() {
  setUpAll(loadVigieFonts);

  testWidgets('settings and the orientation rules render the server data', (
    tester,
  ) async {
    useDesignViewport(tester, height: 1600);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localityRepositoryProvider.overrideWithValue(
            FakeLocalityRepository(localities: const [_locality]),
          ),
          preventionRepositoryProvider.overrideWithValue(
            FakePreventionRepository(
              pages: {
                1: const PreventionMessagesPage(
                  items: [],
                  total: 0,
                  page: 1,
                  pageSize: 20,
                  totalPages: 1,
                ),
              },
            ),
          ),
          reportRepositoryProvider.overrideWithValue(
            FakeReportRepository(
              syndromes: demoSyndromes,
              rules: _rules,
              result: const ReportResult(
                id: 'report-1',
                vigilanceLevel: 'low',
                orientationMessage: 'Message.',
                disclaimer: 'Avis.',
              ),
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
    await tester.tap(find.text('Bouaké'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester);
    await tester.tap(find.text('Prévention'));
    await settle(tester);

    // Planche 8, atteinte par la barre de navigation basse.
    await tester.tap(find.text('Paramètres'));
    await settle(tester);

    // La section « Ma zone » a été retirée de cet écran : la localité se
    // change depuis l'accueil.
    expect(find.text('MA ZONE'), findsNothing);
    expect(find.text('Français'), findsOneWidget);
    expect(find.text('Dioula'), findsOneWidget);
    expect(find.text('Aucun compte nécessaire pour signaler.'), findsOneWidget);
    expect(find.text('Version 1.0'), findsOneWidget);

    // Planche 7, ouverte depuis « À propos ».
    await tester.tap(find.text('Règles d\'orientation').last);
    await settle(tester);

    expect(find.text('QUAND ?'), findsNWidgets(3));
    expect(find.text('QUE FAIRE ?'), findsNWidgets(3));
    expect(find.text('Deux signes de gravité ou plus.'), findsOneWidget);
    expect(
      find.text('Allez tout de suite au centre de santé.'),
      findsOneWidget,
    );
    // Plus de mention de validation : rien n'est validé tant que l'autorité
    // sanitaire ne s'est pas prononcée.
    expect(find.textContaining('validées par'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
