import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_environment.dart';
import 'auth_token.dart';

/// Marqueur à poser sur une requête qui doit porter le jeton professionnel.
///
/// Le jeton n'est jamais attaché par défaut : le parcours citoyen est
/// anonyme, et le contrat interdit de présenter un jeton sur une route
/// publique de signalement.
const authenticatedRequest = 'vigie.authenticated';

/// Adresses des services, relues à chaque reconstruction de l'arbre.
final apiEndpointsProvider = Provider<AppEnvironment>(
  (ref) => appEnvironment.value,
);

final authApiClientProvider = Provider<AuthApiClient>((ref) {
  final client = AuthApiClient(
    baseUrl: ref.watch(apiEndpointsProvider).authBaseUrl,
  );
  client.dio.interceptors.add(_BearerInterceptor(ref));
  return client;
});

final surveillanceApiClientProvider = Provider<SurveillanceApiClient>((ref) {
  final client = SurveillanceApiClient(
    baseUrl: ref.watch(apiEndpointsProvider).surveillanceBaseUrl,
  );
  client.dio.interceptors.add(_BearerInterceptor(ref));
  return client;
});

/// Ajoute `Authorization: Bearer …` aux seules requêtes marquées.
///
/// Le jeton est lu au moment de la requête, pas à la construction du client :
/// une connexion ou une déconnexion s'applique immédiatement.
class _BearerInterceptor extends Interceptor {
  _BearerInterceptor(this._ref);

  final Ref _ref;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.extra[authenticatedRequest] == true) {
      final token = _ref.read(authTokenProvider);
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  /// Un 401 sur une requête professionnelle signifie que la session n'est
  /// plus valable : le jeton est effacé immédiatement, l'espace agent se
  /// referme.
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final wasAuthenticated =
        err.requestOptions.extra[authenticatedRequest] == true;
    if (wasAuthenticated && err.response?.statusCode == 401) {
      _ref.read(authTokenProvider.notifier).write(null);
    }
    handler.next(err);
  }
}

class AuthApiClient {
  AuthApiClient({required String baseUrl}) : dio = _createDio(baseUrl);

  final Dio dio;
}

class SurveillanceApiClient {
  SurveillanceApiClient({required String baseUrl}) : dio = _createDio(baseUrl);

  final Dio dio;
}

/// Dio concatène `baseUrl` et le chemin sans séparateur : sans barre finale,
/// `.../api/v1` + `localities` donnerait `.../api/v1localities`.
Dio _createDio(String baseUrl) => Dio(
  BaseOptions(
    baseUrl: baseUrl.endsWith('/') ? baseUrl : '$baseUrl/',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 15),
    headers: const {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  ),
);
