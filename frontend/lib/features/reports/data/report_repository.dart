import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_clients.dart';
import 'report_models.dart';

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(
    authClient: ref.watch(authApiClientProvider),
    surveillanceClient: ref.watch(surveillanceApiClientProvider),
  ),
);

final syndromesProvider = FutureProvider<List<Syndrome>>(
  (ref) => ref.watch(reportRepositoryProvider).getActiveSyndromes(),
  retry: (_, _) => null,
);

final orientationRulesProvider = FutureProvider<OrientationRules>(
  (ref) => ref.watch(reportRepositoryProvider).getOrientationRules(),
  retry: (_, _) => null,
);

class ReportRepository {
  const ReportRepository({
    required this.authClient,
    required this.surveillanceClient,
  });

  final AuthApiClient authClient;
  final SurveillanceApiClient surveillanceClient;

  Future<List<Syndrome>> getActiveSyndromes() async {
    final response = await authClient.dio.get<List<dynamic>>('syndromes');
    final data = response.data;
    if (data == null) {
      throw const FormatException('Syndromes response must be an array.');
    }
    return data.map(Syndrome.fromJson).toList(growable: false);
  }

  Future<OrientationRules> getOrientationRules() async {
    final response = await surveillanceClient.dio.get<Map<String, dynamic>>(
      'orientation/rules',
    );
    return OrientationRules.fromJson(response.data);
  }

  /// Envoie le signalement. `authenticated` attache le jeton professionnel :
  /// le serveur en déduit `source=asc` et `reported_by`. Le client ne fournit
  /// jamais ces champs lui-même.
  Future<ReportResult> submitReport(
    ReportRequest request, {
    bool authenticated = false,
  }) => submitPayload(request.toJson(), authenticated: authenticated);

  /// Envoi d'un corps déjà constitué.
  ///
  /// Sert à la file d'attente hors ligne : le signalement part exactement
  /// tel qu'il a été saisi, sans rien recalculer. `idempotencyKey` voyage en
  /// en-tête `Idempotency-Key` — un serveur qui ne la connaît pas l'ignore,
  /// un serveur qui l'honore ne crée pas de doublon quand une réponse se
  /// perd.
  Future<ReportResult> submitPayload(
    Map<String, dynamic> payload, {
    bool authenticated = false,
    String? idempotencyKey,
  }) async {
    final response = await surveillanceClient.dio.post<Map<String, dynamic>>(
      'reports',
      data: payload,
      options: Options(
        extra: authenticated ? const {authenticatedRequest: true} : null,
        headers: idempotencyKey == null
            ? null
            : {'Idempotency-Key': idempotencyKey},
      ),
    );
    return ReportResult.fromJson(response.data);
  }
}
