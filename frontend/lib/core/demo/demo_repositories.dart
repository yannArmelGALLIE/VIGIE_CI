import 'dart:math';

import 'package:dio/dio.dart';

import '../../features/asc/data/asc_models.dart';
import '../../features/asc/data/asc_repository.dart';
import '../../features/citizen/data/district.dart';
import '../../features/citizen/data/locality.dart';
import '../../features/citizen/data/locality_repository.dart';
import '../../features/map/data/map_models.dart';
import '../../features/map/data/map_repository.dart';
import '../../features/prevention/data/prevention_models.dart';
import '../../features/prevention/data/prevention_repository.dart';
import '../../features/reports/data/report_models.dart';
import '../../features/reports/data/report_repository.dart';
import '../network/api_clients.dart';

/// Jeu de données de démonstration, le temps que les services Auth et
/// Surveillance soient disponibles.
///
/// Tout ce qui suit vient de la maquette (localités, syndromes, questions de
/// gravité, messages de prévention) ou du contrat d'API (codes, énumérations,
/// consigne du niveau élevé). Rien n'est inventé ici : les conduites à tenir
/// des niveaux faible et modéré restent les textes à trous de la maquette,
/// parce que le contrat impose que ces règles viennent de références
/// sanitaires validées, pas du client.
abstract final class DemoData {
  static const districts = <District>[
    District(id: 'district-autonome', name: 'District autonome'),
    District(id: 'district-gbeke', name: 'Gbêkê'),
    District(id: 'district-poro', name: 'Poro'),
  ];

  static const localities = <Locality>[
    Locality(
      id: 'locality-yamoussoukro',
      name: 'Yamoussoukro',
      districtId: 'district-autonome',
    ),
    Locality(
      id: 'locality-bouake',
      name: 'Bouaké',
      districtId: 'district-gbeke',
    ),
    Locality(
      id: 'locality-korhogo',
      name: 'Korhogo',
      districtId: 'district-poro',
    ),
  ];

  /// Les quatre syndromes de la maquette, avec les codes du contrat.
  static const syndromes = <Syndrome>[
    Syndrome(
      id: 'syndrome-fever-rash',
      code: 'fever_rash',
      name: 'Fièvre avec éruption',
    ),
    Syndrome(
      id: 'syndrome-fever-cough',
      code: 'fever_cough',
      name: 'Fièvre et toux',
    ),
    Syndrome(
      id: 'syndrome-acute-diarrhea',
      code: 'acute_diarrhea',
      name: 'Diarrhée aiguë',
    ),
    Syndrome(
      id: 'syndrome-fever-only',
      code: 'fever_only',
      name: 'Fièvre seule',
    ),
    // Issue pour qui ne se reconnaît dans aucune des quatre tuiles. En
    // production, cette entrée doit exister dans le référentiel du service :
    // le client n'invente pas de syndrome.
    Syndrome(id: 'syndrome-other', code: 'other', name: 'Autre signe'),
  ];

  /// Les signes de danger ci-dessous valent pour tous les syndromes du
  /// référentiel, « autre signe » compris : respirer, tenir debout, ne pas
  /// convulser ne dépendent pas du syndrome déclaré.
  static const _allCodes = [
    'fever_rash',
    'fever_cough',
    'acute_diarrhea',
    'fever_only',
    'other',
  ];

  /// Les quatre questions de la planche 4, mot pour mot.
  static const questions = <OrientationQuestion>[
    OrientationQuestion(
      key: 'difficulty_breathing',
      label: 'La personne a-t-elle du mal à respirer ?',
      syndromeCodes: _allCodes,
    ),
    OrientationQuestion(
      key: 'extreme_weakness',
      label: 'Est-elle très faible ou ne peut-elle plus se lever ?',
      syndromeCodes: _allCodes,
    ),
    OrientationQuestion(
      key: 'convulsions',
      label: 'A-t-elle eu des convulsions ou perdu connaissance ?',
      syndromeCodes: _allCodes,
    ),
  ];

  static const levels = <OrientationLevel>[
    OrientationLevel(
      code: 'low',
      label: 'Faible',
      message:
          '[Conduite à tenir — niveau faible, texte fourni par le '
          'backend]',
    ),
    OrientationLevel(
      code: 'moderate',
      label: 'Modéré',
      message:
          '[Conduite à tenir — niveau modéré, texte fourni par le '
          'backend]',
    ),
    OrientationLevel(
      code: 'high',
      label: 'Élevé',
      // Formulation du contrat d'API.
      message:
          'Rendez-vous sans attendre au centre de santé le plus proche '
          'ou appelez les secours.',
    ),
  ];

  static const disclaimer = 'Cet outil ne pose pas de diagnostic.';

  /// `rules` reste vide : l'écran des règles affiche alors ses textes à
  /// trous, comme la planche 7, au lieu de règles inventées.
  static const orientationRules = OrientationRules(
    questions: questions,
    levels: levels,
    version: 'démo',
    disclaimer: disclaimer,
  );

  static List<PreventionMessage> preventionMessages() {
    final today = DateTime.now();
    return [
      PreventionMessage(
        id: 'message-cough',
        title: 'Toux et fièvre : couvrez votre bouche',
        content:
            'Toussez ou éternuez dans le pli du coude. Aérez la maison '
            'chaque jour.',
        syndromeId: 'syndrome-fever-cough',
        alertId: 'alert-demo',
        sourceUrl: null,
        publishedAt: today.subtract(const Duration(days: 3)),
        isPriority: true,
      ),
      PreventionMessage(
        id: 'message-mosquito',
        title: 'Dormez sous moustiquaire',
        content:
            'Chaque nuit, pour toute la famille, surtout les enfants et '
            'les femmes enceintes.',
        syndromeId: 'syndrome-fever-only',
        alertId: null,
        sourceUrl: null,
        publishedAt: today.subtract(const Duration(days: 6)),
        isPriority: false,
      ),
    ];
  }

  /// Carte citoyenne : les cinq villes de la maquette, avec leurs niveaux de
  /// démonstration. Les coordonnées sont les positions géographiques réelles
  /// des villes ; San-Pédro reste volontairement sans niveau pour montrer le
  /// cas « aucune information sanitaire ».
  static List<MapLocalityHealth> mapLocalities() {
    final updated = DateTime.now().subtract(const Duration(hours: 6));
    return [
      MapLocalityHealth(
        id: 'locality-abidjan',
        name: 'Abidjan',
        districtName: 'District autonome',
        latitude: 5.3453,
        longitude: -4.0244,
        vigilanceLevel: 'low',
        vigilanceLabel: 'Faible',
        updatedAt: updated,
        preventionTitles: const ['Dormez sous moustiquaire'],
      ),
      MapLocalityHealth(
        id: 'locality-yamoussoukro',
        name: 'Yamoussoukro',
        districtName: 'District autonome',
        latitude: 6.8276,
        longitude: -5.2893,
        vigilanceLevel: 'low',
        vigilanceLabel: 'Faible',
        updatedAt: updated,
      ),
      MapLocalityHealth(
        id: 'locality-bouake',
        name: 'Bouaké',
        districtName: 'Gbêkê',
        latitude: 7.6906,
        longitude: -5.0300,
        vigilanceLevel: 'moderate',
        vigilanceLabel: 'Modéré',
        updatedAt: updated,
        preventionTitles: const [
          'Toux et fièvre : couvrez votre bouche',
          'Dormez sous moustiquaire',
        ],
      ),
      MapLocalityHealth(
        id: 'locality-korhogo',
        name: 'Korhogo',
        districtName: 'Poro',
        latitude: 9.4578,
        longitude: -5.6296,
        vigilanceLevel: 'low',
        vigilanceLabel: 'Faible',
        updatedAt: updated,
      ),
      const MapLocalityHealth(
        id: 'locality-san-pedro',
        name: 'San-Pédro',
        districtName: 'San-Pédro',
        latitude: 4.7485,
        longitude: -6.6363,
      ),
    ];
  }

  /// Délai court, pour que les écrans de chargement restent visibles.
  static Future<void> latency() =>
      Future<void>.delayed(const Duration(milliseconds: 350));
}

class DemoLocalityRepository extends LocalityRepository {
  DemoLocalityRepository()
    : super(AuthApiClient(baseUrl: 'http://localhost/api/v1/'));

  @override
  Future<List<Locality>> getActiveLocalities() async {
    await DemoData.latency();
    return DemoData.localities;
  }

  @override
  Future<List<District>> getDistricts() async {
    await DemoData.latency();
    return DemoData.districts;
  }
}

class DemoPreventionRepository extends PreventionRepository {
  DemoPreventionRepository()
    : super(
        surveillanceClient: SurveillanceApiClient(
          baseUrl: 'http://localhost/api/v1/',
        ),
      );

  @override
  Future<PreventionMessagesPage> getPublishedMessages({
    required String localityId,
    int page = 1,
  }) async {
    await DemoData.latency();
    final items = page == 1
        ? DemoData.preventionMessages()
        : const <PreventionMessage>[];
    return PreventionMessagesPage(
      items: items,
      total: DemoData.preventionMessages().length,
      page: page,
      pageSize: 20,
      totalPages: 1,
    );
  }
}

class DemoReportRepository extends ReportRepository {
  DemoReportRepository()
    : super(
        authClient: AuthApiClient(baseUrl: 'http://localhost/api/v1/'),
        surveillanceClient: SurveillanceApiClient(
          baseUrl: 'http://localhost/api/v1/',
        ),
      );

  @override
  Future<List<Syndrome>> getActiveSyndromes() async {
    await DemoData.latency();
    return DemoData.syndromes;
  }

  @override
  Future<OrientationRules> getOrientationRules() async {
    await DemoData.latency();
    return DemoData.orientationRules;
  }

  /// Reproduit l'aperçu de la maquette : aucun « oui » → faible, un seul →
  /// modéré, deux ou plus → élevé. C'est la règle d'affichage du prototype,
  /// pas un protocole clinique ; le vrai calcul appartient au serveur.
  /// Coupure réseau simulée, pour montrer le mode hors ligne pendant une
  /// démonstration sans avoir à couper le Wi-Fi de l'appareil.
  static bool simulateOffline = false;

  @override
  Future<ReportResult> submitPayload(
    Map<String, dynamic> payload, {
    bool authenticated = false,
    String? idempotencyKey,
  }) async {
    await DemoData.latency();
    if (simulateOffline) {
      throw DioException.connectionError(
        requestOptions: RequestOptions(path: 'reports'),
        reason: 'Coupure réseau simulée',
      );
    }
    final answers = payload['severity_answers'];
    final yes = answers is Map<String, dynamic>
        ? answers.values.where((answer) => answer == true).length
        : 0;
    final code = switch (yes) {
      0 => 'low',
      1 => 'moderate',
      _ => 'high',
    };
    final level = DemoData.levels.firstWhere((item) => item.code == code);
    return ReportResult(
      id: 'report-demo-${DateTime.now().millisecondsSinceEpoch}',
      vigilanceLevel: level.code,
      vigilanceIndex: switch (code) {
        'low' => 28,
        'moderate' => 62,
        _ => 91,
      },
      orientationMessage: level.message,
      disclaimer: DemoData.disclaimer,
    );
  }
}

class DemoMapRepository extends MapRepository {
  DemoMapRepository()
    : super(
        surveillanceClient: SurveillanceApiClient(
          baseUrl: 'http://localhost/api/v1/',
        ),
      );

  @override
  Future<List<MapLocalityHealth>> getPublishedMap() async {
    await DemoData.latency();
    return DemoData.mapLocalities();
  }
}

/// Remplace les dépôts par leur version simulée.
///
/// Le type `Override` de Riverpod n'est pas exporté : on laisse donc
/// l'inférence faire, ce qui donne bien un `List<Override>`.
final demoOverrides = [
  localityRepositoryProvider.overrideWithValue(DemoLocalityRepository()),
  preventionRepositoryProvider.overrideWithValue(DemoPreventionRepository()),
  reportRepositoryProvider.overrideWithValue(DemoReportRepository()),
  mapRepositoryProvider.overrideWithValue(DemoMapRepository()),
  authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
  ascReportsRepositoryProvider.overrideWithValue(DemoAscReportsRepository()),
];

/// Compte de démonstration de l'espace agent. En production, les comptes
/// sont créés par les responsables autorisés : l'application n'en crée
/// aucun.
abstract final class DemoAscAccount {
  static const username = 'asc_demo';
  static const password = 'demo2026';

  static const user = AscUser(
    id: 'user-asc-demo',
    username: username,
    role: 'asc',
    fullName: 'Aya Koffi',
    districtId: 'district-gbeke',
    localityId: 'locality-bouake',
  );
}

class DemoAuthRepository extends AuthRepository {
  DemoAuthRepository()
    : super(client: AuthApiClient(baseUrl: 'http://localhost/api/v1/'));

  @override
  Future<AscCredentials> login({
    required String username,
    required String password,
  }) async {
    await DemoData.latency();
    if (username.trim() != DemoAscAccount.username ||
        password != DemoAscAccount.password) {
      throw DioException(
        requestOptions: RequestOptions(path: 'auth/login'),
        response: Response<void>(
          statusCode: 401,
          requestOptions: RequestOptions(path: 'auth/login'),
        ),
      );
    }
    return const AscCredentials(
      accessToken: 'jeton-de-demonstration',
      user: DemoAscAccount.user,
      expiresIn: 3600,
    );
  }

  @override
  Future<AscUser> me(String token) async {
    await DemoData.latency();
    return DemoAscAccount.user;
  }
}

class DemoAscReportsRepository extends AscReportsRepository {
  DemoAscReportsRepository()
    : super(client: SurveillanceApiClient(baseUrl: 'http://localhost/api/v1/'));

  /// Signalements ajoutés pendant la démonstration, en tête de liste.
  static final sent = <AscReport>[];

  /// Historique de démonstration : 45 jours de signalements pour la
  /// localité, afin que le graphique d'activité ait de quoi montrer. Tiré
  /// d'une graine fixe pour que la démonstration soit reproductible.
  static List<AscReport> _history(DateTime now) {
    final random = Random(20261206);
    const syndromes = [
      'syndrome-fever-cough',
      'syndrome-acute-diarrhea',
      'syndrome-fever-only',
      'syndrome-fever-rash',
    ];
    const levels = ['low', 'low', 'moderate', 'moderate', 'high'];
    const ages = ['0-4', '5-14', '15-24', '25-44', '45-64', '65+'];
    const sexes = ['female', 'male', 'unspecified'];

    final reports = <AscReport>[];
    for (var day = 0; day < 45; day++) {
      // Plus dense sur les deux dernières semaines : une épidémie qui monte.
      final count = day < 14 ? random.nextInt(4) : random.nextInt(2);
      for (var index = 0; index < count; index++) {
        final createdAt = now.subtract(
          Duration(days: day, hours: random.nextInt(10) + 7),
        );
        reports.add(
          AscReport(
            id: 'report-demo-$day-$index',
            syndromeId: syndromes[random.nextInt(syndromes.length)],
            localityId: DemoAscAccount.user.localityId ?? 'locality-bouake',
            onsetDate: _day(createdAt.subtract(const Duration(days: 1))),
            createdAt: createdAt,
            vigilanceLevel: levels[random.nextInt(levels.length)],
            ageGroup: ages[random.nextInt(ages.length)],
            sex: sexes[random.nextInt(sexes.length)],
            householdCount: random.nextInt(5) + 1,
            source: 'asc',
            // Le service réel ne renvoie pas d'état : la démonstration en
            // pose un pour montrer la carte d'activité complète. Les plus
            // récents sont encore en attente, les plus anciens traités.
            status: day >= 2 && random.nextInt(3) != 0 ? 'traité' : 'transmis',
            severityAnswers: const {},
          ),
        );
      }
    }
    reports.sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return reports;
  }

  @override
  Future<AscReportsPage> page({
    String? localityId,
    DateTime? startDate,
    DateTime? endDate,
    int page = 1,
    int pageSize = 50,
  }) async {
    final all = await myReports(localityId: localityId);
    final from = (page - 1) * pageSize;
    final items = from >= all.length
        ? const <AscReport>[]
        : all.sublist(from, (from + pageSize).clamp(0, all.length));
    return AscReportsPage(
      items: items,
      total: all.length,
      page: page,
      pageSize: pageSize,
      totalPages: (all.length / pageSize).ceil().clamp(1, 999),
    );
  }

  @override
  Future<List<AscReport>> myReports({
    String? localityId,
    DateTime? startDate,
    DateTime? endDate,
    int maxPages = 8,
    int pageSize = 100,
  }) async {
    await DemoData.latency();
    return [...sent.reversed, ..._history(DateTime.now())];
  }

  @override
  Future<AscReport> report(String id) async {
    final all = await myReports();
    return all.firstWhere(
      (item) => item.id == id,
      orElse: () => throw const FormatException('Signalement introuvable.'),
    );
  }

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
