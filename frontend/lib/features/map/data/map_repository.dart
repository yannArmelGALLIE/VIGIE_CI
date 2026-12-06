import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_clients.dart';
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

final mapLocalitiesProvider = FutureProvider<List<MapLocalityHealth>>(
  (ref) => ref.watch(mapRepositoryProvider).getPublishedMap(),
  retry: (_, _) => null,
);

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
}
