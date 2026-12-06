import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter/services.dart'
    show FontLoader, MethodChannel, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/core/network/api_clients.dart';
import 'package:vigie_ci_frontend/core/offline/local_store.dart';
import 'package:vigie_ci_frontend/features/citizen/data/district.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality_repository.dart';
import 'package:vigie_ci_frontend/features/prevention/data/prevention_models.dart';
import 'package:vigie_ci_frontend/features/prevention/data/prevention_repository.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_models.dart';
import 'package:vigie_ci_frontend/features/reports/data/report_repository.dart';

/// En test, Flutter mesure le texte avec sa police carrée de test : les
/// largeurs de la maquette ne sont respectées qu'en chargeant les vraies
/// familles déclarées dans `pubspec.yaml`.
/// Dossier de travail des tests : la file hors ligne y écrit ses fichiers.
///
/// Un dossier par exécution, pour qu'un test n'hérite pas de ce qu'un autre
/// a laissé.
final testStorage = Directory.systemTemp.createTempSync('vigie_test');

/// Vide la file des signalements en attente entre deux tests.
void clearPendingReports() {
  final file = File('${testStorage.path}/vigie/pending_reports.json');
  if (file.existsSync()) file.deleteSync();
}

Future<void> loadVigieFonts() async {
  // Les cartes utilisent path_provider pour leur cache ; le canal n'existe
  // pas dans les tests de widgets.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => testStorage.path,
      );

  const families = <String, List<int>>{
    'Figtree': [400, 500, 600, 700, 800],
    'JetBrainsMono': [400, 700],
    'Montserrat': [500, 600, 700, 800],
    'Inter': [400, 500, 600, 700],
    'Nunito': [500, 600, 700, 800, 900],
    'PlusJakartaSans': [500, 600, 700, 800],
  };

  for (final family in families.entries) {
    final loader = FontLoader(family.key);
    for (final weight in family.value) {
      loader.addFont(rootBundle.load('assets/fonts/${family.key}-$weight.ttf'));
    }
    await loader.load();
  }
}

/// Les planches sont dessinées sur une largeur de 390 ; la hauteur est
/// agrandie pour que l'écran testé tienne sans défilement.
void useDesignViewport(WidgetTester tester, {double height = 844}) {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Les écrans de la maquette contiennent des animations en boucle (carte
/// vivante, pastille « En direct », cœur de la planche 4) : `pumpAndSettle`
/// ne se stabiliserait jamais, on avance donc d'un nombre fixe d'images.
Future<void> settle(WidgetTester tester, {int frames = 10}) async {
  for (var index = 0; index < frames; index++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

class FakeLocalityRepository extends LocalityRepository {
  FakeLocalityRepository({
    required this.localities,
    this.districts = const [
      District(id: 'district-1', name: 'Gbêkê'),
      District(id: 'district-2', name: 'Haut-Sassandra'),
    ],
    this.failFirstRequest = false,
  }) : super(AuthApiClient(baseUrl: 'http://localhost/api/v1'));

  final List<Locality> localities;
  final List<District> districts;
  final bool failFirstRequest;

  int localityRequests = 0;

  @override
  Future<List<Locality>> getActiveLocalities() async {
    localityRequests += 1;
    if (failFirstRequest && localityRequests == 1) {
      throw const FormatException('Localities response must be an array.');
    }
    return localities;
  }

  @override
  Future<List<District>> getDistricts() async => districts;
}

class FakePreventionRepository extends PreventionRepository {
  FakePreventionRepository({required this.pages})
    : super(
        surveillanceClient: SurveillanceApiClient(
          baseUrl: 'http://localhost/api/v1',
        ),
      );

  /// Réponse renvoyée pour chaque numéro de page demandé.
  final Map<int, PreventionMessagesPage> pages;

  String? requestedLocalityId;
  final List<int> requestedPages = [];

  @override
  Future<PreventionMessagesPage> getPublishedMessages({
    required String localityId,
    int page = 1,
  }) async {
    requestedLocalityId = localityId;
    requestedPages.add(page);
    final response = pages[page];
    if (response == null) {
      throw const FormatException('Prevention response is malformed.');
    }
    return response;
  }
}

class FakeReportRepository extends ReportRepository {
  FakeReportRepository({
    required this.syndromes,
    required this.rules,
    required this.result,
  }) : super(
         authClient: AuthApiClient(baseUrl: 'http://localhost/api/v1'),
         surveillanceClient: SurveillanceApiClient(
           baseUrl: 'http://localhost/api/v1',
         ),
       );

  final List<Syndrome> syndromes;
  final OrientationRules rules;
  final ReportResult result;

  /// Corps exact du dernier envoi, tel qu'il part sur le réseau.
  Map<String, dynamic>? submitted;

  /// Clé d'idempotence reçue, quand l'envoi vient de la file hors ligne.
  String? submittedKey;

  @override
  Future<List<Syndrome>> getActiveSyndromes() async => syndromes;

  @override
  Future<OrientationRules> getOrientationRules() async => rules;

  /// Vrai quand le signalement est parti avec le jeton professionnel.
  bool submittedAuthenticated = false;

  @override
  Future<ReportResult> submitPayload(
    Map<String, dynamic> payload, {
    bool authenticated = false,
    String? idempotencyKey,
  }) async {
    submitted = payload;
    submittedAuthenticated = authenticated;
    submittedKey = idempotencyKey;
    return result;
  }
}

/// Les quatre syndromes du référentiel, dans l'ordre de la planche 3.
const demoSyndromes = <Syndrome>[
  Syndrome(id: 'syndrome-1', code: 'fever_rash', name: 'Fièvre et boutons'),
  Syndrome(id: 'syndrome-2', code: 'fever_cough', name: 'Fièvre et toux'),
  Syndrome(
    id: 'syndrome-3',
    code: 'acute_diarrhea',
    name: 'Diarrhée importante',
  ),
  Syndrome(id: 'syndrome-4', code: 'fever_only', name: 'Fièvre seule'),
];

/// Les quatre questions de gravité de la planche 4.
const demoRules = OrientationRules(questions: demoSeverityQuestions);

const demoSeverityQuestions = <OrientationQuestion>[
  OrientationQuestion(
    key: 'breathing_difficulty',
    label: 'A-t-elle du mal à respirer ?',
    syndromeCodes: ['fever_cough', 'fever_only'],
  ),
  OrientationQuestion(
    key: 'extreme_weakness',
    label: 'Est-elle très faible ou sans force ?',
    syndromeCodes: ['fever_cough', 'fever_only'],
  ),
  OrientationQuestion(
    key: 'convulsions',
    label: 'A-t-elle eu des convulsions ?',
    syndromeCodes: ['fever_cough'],
  ),
  OrientationQuestion(
    key: 'cannot_drink',
    label: 'Arrive-t-elle à boire ?',
    syndromeCodes: ['fever_cough'],
  ),
];

/// Magasin local en mémoire.
///
/// Les tests de widgets tournent sous une horloge simulée : une écriture
/// disque réelle ne se terminerait jamais. La persistance sur fichier est
/// vérifiée à part, dans `offline_queue_test.dart`.
class MemoryStore extends LocalStore {
  MemoryStore() : super(_noDirectory);

  static Future<Directory> _noDirectory() async =>
      throw UnsupportedError('Magasin en mémoire');

  final _lists = <String, List<Map<String, dynamic>>>{};
  final _objects = <String, Map<String, dynamic>>{};

  @override
  Future<List<Map<String, dynamic>>> readList(String name) async =>
      _lists[name] ?? const [];

  @override
  Future<void> writeList(
    String name,
    List<Map<String, dynamic>> items,
  ) async => _lists[name] = items;

  @override
  Future<Map<String, dynamic>?> readObject(String name) async =>
      _objects[name];

  @override
  Future<void> writeObject(String name, Map<String, dynamic>? value) async {
    if (value == null) {
      _objects.remove(name);
    } else {
      _objects[name] = value;
    }
  }
}
