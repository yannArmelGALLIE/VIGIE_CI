import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_clients.dart';
import 'asc_models.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(client: ref.watch(authApiClientProvider)),
);

final ascReportsRepositoryProvider = Provider<AscReportsRepository>(
  (ref) =>
      AscReportsRepository(client: ref.watch(surveillanceApiClientProvider)),
);

/// Authentification professionnelle (service Auth, port 8001).
///
/// Routes du contrat : `POST /auth/login` et `GET /auth/me`. Le mot de passe
/// ne quitte jamais cette couche et n'est jamais journalisé.
class AuthRepository {
  const AuthRepository({required this.client});

  final AuthApiClient client;

  Future<AscCredentials> login({
    required String username,
    required String password,
  }) async {
    final response = await client.dio.post<Map<String, dynamic>>(
      'auth/login',
      data: {'username': username, 'password': password},
    );
    return AscCredentials.fromJson(response.data);
  }

  /// Vérifie que la session est toujours valide et rafraîchit le profil.
  Future<AscUser> me(String token) async {
    final response = await client.dio.get<Map<String, dynamic>>(
      'auth/me',
      options: Options(extra: const {authenticatedRequest: true}),
    );
    return AscUser.fromJson(response.data);
  }
}

/// Signalements de la zone de l'agent (service Surveillance, port 8002).
///
/// `GET /reports` renvoie une **page** `{items, total, page, page_size,
/// total_pages}`, triée par `created_at` décroissant côté serveur. Les seuls
/// filtres acceptés sont `source`, `locality_id`, `syndrome_id`,
/// `start_date`, `end_date`, `page` et `page_size` : ni `limit`, ni `sort`,
/// ni `status`.
///
/// Le périmètre est appliqué par le serveur à partir du jeton : l'agent voit
/// les signalements de **sa localité**, pas seulement les siens.
class AscReportsRepository {
  const AscReportsRepository({required this.client});

  final SurveillanceApiClient client;

  /// Une page de signalements.
  Future<AscReportsPage> page({
    String? localityId,
    DateTime? startDate,
    DateTime? endDate,
    int page = 1,
    int pageSize = 50,
  }) async {
    String day(DateTime date) =>
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    final query = <String, Object>{
      'source': 'asc',
      'page': page,
      'page_size': pageSize,
      'locality_id': ?localityId,
      if (startDate != null) 'start_date': day(startDate),
      if (endDate != null) 'end_date': day(endDate),
    };
    final response = await client.dio.get<Map<String, dynamic>>(
      'reports',
      queryParameters: query,
      options: Options(extra: const {authenticatedRequest: true}),
    );
    return AscReportsPage.fromJson(response.data);
  }

  /// Toutes les pages, pour que le graphique d'activité porte sur la période
  /// entière. Le nombre d'appels est borné : au-delà, la liste est tronquée
  /// plutôt que de boucler indéfiniment.
  Future<List<AscReport>> myReports({
    String? localityId,
    DateTime? startDate,
    DateTime? endDate,
    int maxPages = 8,
    int pageSize = 100,
  }) async {
    final collected = <AscReport>[];
    var current = 1;
    while (current <= maxPages) {
      final result = await page(
        localityId: localityId,
        startDate: startDate,
        endDate: endDate,
        page: current,
        pageSize: pageSize,
      );
      collected.addAll(result.items);
      if (result.items.isEmpty || current >= result.totalPages) break;
      current++;
    }
    return List.unmodifiable(collected);
  }

  Future<AscReport> report(String id) async {
    final response = await client.dio.get<Map<String, dynamic>>(
      'reports/$id',
      options: Options(extra: const {authenticatedRequest: true}),
    );
    return AscReport.fromJson(response.data);
  }
}
