import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_models.dart';
import 'package:vigie_ci_frontend/features/reports/presentation/vigilance_screen.dart';

import 'support/fakes.dart';

ReportResult _result(String level, {int? index}) => ReportResult(
  id: 'report-1',
  vigilanceLevel: level,
  orientationMessage: 'Conduite à tenir fournie par le serveur.',
  disclaimer: 'Cet outil ne pose pas de diagnostic.',
  vigilanceIndex: index,
);

Future<void> _pump(WidgetTester tester, ReportResult result) async {
  useDesignViewport(tester, height: 1600);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(home: VigilanceScreen(result: result)),
    ),
  );
  await settle(tester, frames: 20);
}

void main() {
  setUpAll(loadVigieFonts);

  for (final (level, label) in const [
    ('low', 'Faible'),
    ('moderate', 'Modérée'),
    ('high', 'Élevée'),
  ]) {
    testWidgets('level $level shows $label and the disclaimer once', (
      tester,
    ) async {
      await _pump(tester, _result(level, index: 42));

      expect(find.text('Vigilance'), findsOneWidget);
      expect(find.text(label), findsOneWidget);
      expect(find.text('Cet outil ne pose pas de diagnostic'), findsOneWidget);
      expect(find.text('INDICE DE VIGILANCE'), findsOneWidget);
      expect(find.text("Que faire maintenant · aujourd'hui"), findsOneWidget);
      // Aucun bouton « Centre de santé ».
      expect(find.textContaining('Centre de santé'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the high level offers the emergency call', (tester) async {
    await _pump(tester, _result('high', index: 91));
    expect(find.text('Appeler les secours'), findsOneWidget);
    expect(find.text('Alertes de ma zone'), findsNothing);
    expect(find.text('Rendez-vous au centre de santé'), findsOneWidget);
  });

  testWidgets('a lower level offers the zone alerts instead', (tester) async {
    await _pump(tester, _result('moderate', index: 62));
    expect(find.text('Appeler les secours'), findsNothing);
    expect(find.text('Alertes de ma zone'), findsOneWidget);
  });

  testWidgets('sans indice du serveur, le cadran montre le niveau', (
    tester,
  ) async {
    // Le serveur ne publie pas d'indice : le cadran retombe sur le repère
    // de la maquette qui correspond au niveau qu'il a décidé.
    await _pump(tester, _result('low'));
    expect(find.text('28'), findsOneWidget);
    expect(find.text('%'), findsOneWidget);
    expect(find.text('—'), findsNothing);
  });

  testWidgets('un indice publié par le serveur est affiché tel quel', (
    tester,
  ) async {
    await _pump(tester, _result('high', index: 77));
    expect(find.text('77'), findsOneWidget);
  });

  testWidgets('the sent banner shows then goes away on its own', (
    tester,
  ) async {
    await _pump(tester, _result('low', index: 28));
    expect(find.text('Signalement envoyé'), findsOneWidget);

    // Il disparaît tout seul après trois secondes.
    await tester.pump(const Duration(seconds: 3));
    await settle(tester, frames: 20);
    expect(find.text('Signalement envoyé'), findsNothing);
  });

  testWidgets('an unsupported level shows nothing at all', (tester) async {
    await _pump(tester, _result('critical'));
    expect(find.text('Vigilance'), findsNothing);
    expect(find.textContaining('Faible'), findsNothing);
  });
}
