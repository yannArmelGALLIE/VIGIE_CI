import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/app/vigie_app.dart';
import 'package:vigie_ci_frontend/core/demo/demo_repositories.dart';
import 'package:vigie_ci_frontend/core/design/figures.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality.dart';
import 'package:vigie_ci_frontend/features/reports/application/report_draft.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality_repository.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_models.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_repository.dart';

import 'support/fakes.dart';

const _locality = Locality(
  id: 'locality-yamoussoukro',
  name: 'Yamoussoukro',
  districtId: 'district-1',
);

String _isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

void main() {
  setUpAll(loadVigieFonts);

  testWidgets('the two report steps feed the API contract payload', (
    tester,
  ) async {
    useDesignViewport(tester, height: 2600);

    final reports = FakeReportRepository(
      syndromes: demoSyndromes,
      rules: demoRules,
      result: const ReportResult(
        id: 'report-1',
        vigilanceLevel: 'high',
        orientationMessage: 'Message d’orientation fourni par le serveur.',
        disclaimer: 'Information générale.',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localityRepositoryProvider.overrideWithValue(
            FakeLocalityRepository(localities: const [_locality]),
          ),
          reportRepositoryProvider.overrideWithValue(reports),
        ],
        child: const VigieApp(),
      ),
    );
    await settle(tester);

    await tester.tap(find.text('Commencer'));
    await settle(tester);
    await tester.tap(find.text('Continuer comme citoyen'));
    await settle(tester);
    await tester.tap(find.text('Yamoussoukro'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester);

    // Planche 2 → planche 3.
    await tester.tap(find.text('Signaler maintenant'));
    await settle(tester);
    expect(find.text('Racontez-nous\nce qui se passe'), findsOneWidget);

    // Étape 1 : « Continuer » sans réponse affiche ce qui manque.
    await tester.tap(find.text('Continuer'));
    await settle(tester);
    expect(
      find.text('Il manque : les signes, la date, l’âge, le sexe'),
      findsOneWidget,
    );

    await tester.tap(find.text('Fièvre et toux'));
    await settle(tester);
    await tester.tap(find.text('Hier'));
    await settle(tester);
    await tester.tap(find.text('Adulte'));
    await settle(tester);
    await tester.tap(find.text('Une femme'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Une personne de plus'));
    await settle(tester);
    expect(find.text('2'), findsWidgets);

    await tester.tap(find.text('Continuer'));
    await settle(tester);

    // Étape 2 : les quatre questions de gravité du serveur.
    expect(find.text('Comment va la personne ?'), findsOneWidget);
    expect(find.text('A-t-elle du mal à respirer ?'), findsOneWidget);

    // Envoyer sans réponse rappelle ce qui reste à remplir.
    await tester.tap(find.text('Voir mon conseil'));
    await settle(tester);
    expect(
      find.text('Répondez aux 4 question(s) restante(s).'),
      findsOneWidget,
    );

    await tester.tap(find.text('Oui').first);
    await settle(tester);
    for (var question = 1; question < 4; question++) {
      await tester.tap(find.text('Non').at(question));
      await settle(tester);
    }

    // Une seule réponse « oui » : l'aperçu local annonce « Modéré ».
    expect(find.text('Modéré'), findsWidgets);

    await tester.tap(find.text('Voir mon conseil'));
    // L'écran de vigilance envoie puis affiche l'analyse au moins 2,5 s.
    await settle(tester, frames: 70);

    final request = reports.submitted;
    expect(request, isNotNull);
    expect(request, {
      'syndrome_id': 'syndrome-2',
      'locality_id': 'locality-yamoussoukro',
      'onset_date': _isoDate(DateTime.now().subtract(const Duration(days: 1))),
      'age_group': '25-44',
      'sex': 'female',
      'household_count': 2,
      'severity_answers': {
        'breathing_difficulty': true,
        'extreme_weakness': false,
        'convulsions': false,
        'cannot_drink': false,
      },
    });

    // Écran de vigilance : le niveau vient du serveur.
    expect(find.text('Vigilance'), findsOneWidget);
    expect(find.text('Élevée'), findsOneWidget);
    expect(find.text('Cet outil ne pose pas de diagnostic'), findsOneWidget);
    expect(find.text('Appeler les secours'), findsOneWidget);
    expect(find.text('Rendez-vous au centre de santé'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('« Autre signe » reçoit aussi les questions de gravité', (
    tester,
  ) async {
    useDesignViewport(tester, height: 2600);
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
    await settle(tester);
    await tester.tap(find.text('Signaler maintenant'));
    await settle(tester, frames: 20);

    await tester.tap(find.text('Autre signe'));
    await settle(tester);
    await tester.tap(find.text('Hier'));
    await settle(tester);
    await tester.tap(find.text('Adulte'));
    await settle(tester);
    await tester.tap(find.text('Une femme'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester, frames: 20);

    expect(find.text('La personne a-t-elle du mal à respirer ?'), findsOneWidget);
    expect(
      find.text('Aucune question complémentaire n\'est configurée.'),
      findsNothing,
    );
  });

  testWidgets('sans question publiée, les signes de danger sont posés', (
    tester,
  ) async {
    useDesignViewport(tester, height: 2600);
    final reports = _EmptyRulesRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localityRepositoryProvider.overrideWithValue(
            FakeLocalityRepository(localities: const [_locality]),
          ),
          reportRepositoryProvider.overrideWithValue(reports),
        ],
        child: const VigieApp(),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Commencer'));
    await settle(tester);
    await tester.tap(find.text('Continuer comme citoyen'));
    await settle(tester);
    await tester.tap(find.text('Yamoussoukro'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester);
    await tester.tap(find.text('Signaler maintenant'));
    await settle(tester, frames: 20);
    await tester.tap(find.text('Fièvre et toux'));
    await settle(tester);
    await tester.tap(find.text('Hier'));
    await settle(tester);
    await tester.tap(find.text('Adulte'));
    await settle(tester);
    await tester.tap(find.text('Une femme'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester, frames: 20);

    // Les trois signes de danger du cahier des charges prennent le relais.
    expect(find.text('La personne a-t-elle du mal à respirer ?'), findsOneWidget);
    expect(find.text('A-t-elle eu des convulsions ou perdu connaissance ?'),
        findsOneWidget);

    for (var index = 0; index < 3; index++) {
      await tester.tap(find.text('Non').at(index));
      await settle(tester);
    }
    await tester.tap(find.text('Voir mon conseil'));
    await settle(tester, frames: 70);

    // Et leurs réponses partent bien au serveur, qui reste seul juge.
    expect(reports.submitted!['severity_answers'], {
      'difficulty_breathing': false,
      'extreme_weakness': false,
      'convulsions': false,
    });
  });

  testWidgets('a failed submission keeps the answers and offers a retry', (
    tester,
  ) async {
    useDesignViewport(tester, height: 2600);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localityRepositoryProvider.overrideWithValue(
            FakeLocalityRepository(localities: const [_locality]),
          ),
          reportRepositoryProvider.overrideWithValue(
            _FailingReportRepository(),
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
    await tester.tap(find.text('Yamoussoukro'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester);
    await tester.tap(find.text('Signaler maintenant'));
    await settle(tester);

    await tester.tap(find.text('Fièvre seule'));
    await settle(tester);
    await tester.tap(find.text('Aujourd\'hui'));
    await settle(tester);
    await tester.tap(find.text('Bébé'));
    await settle(tester);
    await tester.tap(find.text('Un homme'));
    await settle(tester);
    await tester.tap(find.text('Continuer'));
    await settle(tester);

    // « Fièvre seule » ne reçoit que deux des quatre questions du service.
    expect(find.text('A-t-elle du mal à respirer ?'), findsOneWidget);
    expect(find.text('Arrive-t-elle à boire ?'), findsNothing);
    for (var question = 0; question < 2; question++) {
      await tester.tap(find.text('Non').at(question));
      await settle(tester);
    }
    await tester.tap(find.text('Voir mon conseil'));
    await settle(tester, frames: 40);

    // L'échec reste sur l'écran de vigilance, sans aucun niveau affiché.
    expect(find.textContaining('Pas de connexion.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    // Aucun niveau n'est annoncé : on reste à l'étape 2.
    expect(find.text('Élevée'), findsNothing);
    expect(find.text('Modérée'), findsNothing);
    expect(find.text('Comment va la personne ?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('report request serializes only the API contract fields', () {
    const request = ReportRequest(
      syndromeId: 'syndrome-1',
      localityId: 'locality-1',
      onsetDate: '2026-03-15',
      ageGroup: '25-44',
      sex: 'unspecified',
      householdCount: 2,
      severityAnswers: {'breathing_difficulty': true},
    );

    expect(request.toJson(), {
      'syndrome_id': 'syndrome-1',
      'locality_id': 'locality-1',
      'onset_date': '2026-03-15',
      'age_group': '25-44',
      'sex': 'unspecified',
      'household_count': 2,
      'severity_answers': {'breathing_difficulty': true},
    });
  });

  test('several age ranges can be chosen, the youngest is sent', () {
    const empty = ReportDraftState();
    expect(empty.missing, contains('l’âge'));

    final chosen = empty.copyWith(ages: {AgeBucket.all[2], AgeBucket.all[1]});
    expect(chosen.missing, isNot(contains('l’âge')));
    expect(ReportDraft.apiAge(chosen.ages)?.apiValue, '5-14');
    expect(ReportDraft.apiAge(const {}), isNull);
  });

  test('report result rejects an unsupported vigilance level', () {
    expect(
      () => ReportResult.fromJson({
        'id': 'report-1',
        'vigilance_level': 'critical',
        'orientation': {'message': 'Message.', 'disclaimer': 'Avis.'},
      }),
      throwsFormatException,
    );
  });
}

class _FailingReportRepository extends FakeReportRepository {
  _FailingReportRepository()
    : super(
        syndromes: demoSyndromes,
        rules: demoRules,
        result: const ReportResult(
          id: 'report-1',
          vigilanceLevel: 'low',
          orientationMessage: 'Message.',
          disclaimer: 'Avis.',
        ),
      );

  @override
  Future<ReportResult> submitPayload(
    Map<String, dynamic> payload, {
    bool authenticated = false,
    String? idempotencyKey,
  }) async => throw const FormatException('Pas de connexion.');
}

/// Quand le service ne publie aucune question — son mode
/// `pending_validation` en renvoie zéro — l'étape 2 ne doit pas rester vide.
class _EmptyRulesRepository extends FakeReportRepository {
  _EmptyRulesRepository()
    : super(
        syndromes: demoSyndromes,
        rules: const OrientationRules(questions: []),
        result: const ReportResult(
          id: 'report-1',
          vigilanceLevel: 'low',
          orientationMessage: 'Message.',
          disclaimer: 'Avis.',
        ),
      );
}
