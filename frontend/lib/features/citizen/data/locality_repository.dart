import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_clients.dart';
import 'district.dart';
import 'locality.dart';

final localityRepositoryProvider = Provider<LocalityRepository>(
  (ref) => LocalityRepository(ref.watch(authApiClientProvider)),
);

final localitiesProvider = FutureProvider<List<Locality>>(
  (ref) => ref.watch(localityRepositoryProvider).getActiveLocalities(),
  retry: (_, _) => null,
);

/// Districts actifs, indexés par identifiant : la maquette affiche le district
/// sous le nom de la localité.
final districtNamesProvider = FutureProvider<Map<String, String>>((ref) async {
  final districts = await ref.watch(localityRepositoryProvider).getDistricts();
  return {for (final district in districts) district.id: district.name};
}, retry: (_, _) => null);

class LocalityRepository {
  const LocalityRepository(this._client);

  final AuthApiClient _client;

  Future<List<Locality>> getActiveLocalities() async {
    final response = await _client.dio.get<List<dynamic>>('localities');
    final data = response.data;
    if (data == null) {
      throw const FormatException('Localities response must be an array.');
    }

    final localities = data.map(Locality.fromJson).toList();
    localities.sort(
      (left, right) =>
          left.name.toLowerCase().compareTo(right.name.toLowerCase()),
    );
    return localities;
  }

  Future<List<District>> getDistricts() async {
    final response = await _client.dio.get<List<dynamic>>('districts');
    final data = response.data;
    if (data == null) {
      throw const FormatException('Districts response must be an array.');
    }
    return data.map(District.fromJson).toList(growable: false);
  }
}
