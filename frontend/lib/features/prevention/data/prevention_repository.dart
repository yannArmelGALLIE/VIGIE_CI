import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_clients.dart';
import 'prevention_models.dart';

final preventionRepositoryProvider = Provider<PreventionRepository>(
  (ref) => PreventionRepository(
    surveillanceClient: ref.watch(surveillanceApiClientProvider),
  ),
);

class PreventionRepository {
  const PreventionRepository({required this.surveillanceClient});

  final SurveillanceApiClient surveillanceClient;

  Future<PreventionMessagesPage> getPublishedMessages({
    required String localityId,
    int page = 1,
  }) async {
    final response = await surveillanceClient.dio.get<Map<String, dynamic>>(
      'prevention/messages',
      queryParameters: {
        'locality_id': localityId,
        'page': page,
        'page_size': 20,
      },
    );
    return PreventionMessagesPage.fromJson(response.data);
  }
}
