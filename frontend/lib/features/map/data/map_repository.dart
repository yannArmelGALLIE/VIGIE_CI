import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_clients.dart';
import '../../citizen/data/locality.dart';
import '../../citizen/data/locality_repository.dart';
import 'map_models.dart';

/// Chemin pressenti pour la carte publique, relatif à la base `/api/v1/`.
///
/// Il reste à valider avec l'équipe backend : le contrat ne liste aujourd'hui
/// que `GET /map/localities`, en bonus et réservé au superviseur. Tant que la
/// route n'existe pas, l'application tourne sur le dépôt de démonstration.
const kPublicMapPath = 'public/map/localities';

final mapRepositoryProvider = Provider<MapRepository>(
  (ref) => MapRepository(
    surveillanceClient: ref.watch(surveillanceApiClientProvider),
  ),
);

/// Carte affichée.
///
/// Le service ne publie pas encore de carte agrégée. Plutôt que de laisser
/// un écran vide, on la reconstruit à partir du référentiel : les localités
/// y portent déjà leurs coordonnées. Le niveau de vigilance, lui, n'est pas
/// deviné — il reste nul tant que personne ne le publie, et la légende le
/// dit.
final mapLocalitiesProvider = FutureProvider<List<MapLocalityHealth>>((
  ref,
) async {
  try {
    return await ref.watch(mapRepositoryProvider).getPublishedMap();
  } on MapNotPublished {
    return ref.watch(mapRepositoryProvider).fromReferential(
      localities: await ref.watch(localitiesProvider.future),
      districtNames: await ref.watch(districtNamesProvider.future),
    );
  }
}, retry: (_, _) => null);

/// La carte agrégée est une route bonus du contrat, aujourd'hui réservée au
/// superviseur. Si le service la refuse, l'écran le dit clairement au lieu
/// d'annoncer une panne de réseau.
class MapAccessDenied implements Exception {
  const MapAccessDenied();
}

/// La route n'existe pas encore côté service (404) : l'équipe backend l'a
/// confirmé le 6 décembre 2026, aucune carte agrégée n'est publiée. L'écran
/// le dit au lieu d'annoncer une panne de réseau.
class MapNotPublished implements Exception {
  const MapNotPublished();
}

/// Service isolé : c'est le seul point à brancher le jour où la route existe.
class MapRepository {
  const MapRepository({required this.surveillanceClient});

  final SurveillanceApiClient surveillanceClient;

  Future<List<MapLocalityHealth>> getPublishedMap() async {
    final Response<List<dynamic>> response;
    try {
      response = await surveillanceClient.dio.get<List<dynamic>>(
        kPublicMapPath,
      );
    } on DioException catch (exception) {
      if (exception.response?.statusCode == 403) {
        throw const MapAccessDenied();
      }
      if (exception.response?.statusCode == 404) {
        throw const MapNotPublished();
      }
      rethrow;
    }
    final data = response.data;
    if (data == null) {
      throw const FormatException('Map response must be an array.');
    }
    return data.map(MapLocalityHealth.fromJson).toList(growable: false);
  }

  /// Carte de repli, bâtie sur le référentiel des localités.
  ///
  /// Chaque point est une localité réelle, placée à ses vraies
  /// coordonnées. Aucun niveau n'est attribué : la carte montre le pays et
  /// ses localités, pas une situation sanitaire inventée.
  List<MapLocalityHealth> fromReferential({
    required List<Locality> localities,
    required Map<String, String> districtNames,
  }) => [
    for (final locality in localities)
      if (locality.isLocated)
        MapLocalityHealth(
          id: locality.id,
          name: locality.name,
          latitude: locality.latitude!,
          longitude: locality.longitude!,
          districtName: districtNames[locality.districtId],
        ),
  ];
}
