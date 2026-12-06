import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../map/data/map_models.dart';
import '../../map/data/map_repository.dart';
import '../../prevention/data/prevention_models.dart';
import '../../prevention/data/prevention_repository.dart';
import 'asc_session.dart';

/// Messages de prévention publiés pour la zone de l'agent connecté.
final ascZoneMessagesProvider = FutureProvider<List<PreventionMessage>>((
  ref,
) async {
  final locality = ref.watch(ascSessionProvider).user?.localityId;
  if (locality == null) return const <PreventionMessage>[];
  final page = await ref
      .watch(preventionRepositoryProvider)
      .getPublishedMessages(localityId: locality);
  return page.items;
}, retry: (_, _) => null);

/// Vigilance publiée pour la zone de l'agent, extraite de la carte.
final ascZoneHealthProvider = Provider<AsyncValue<MapLocalityHealth?>>((ref) {
  final locality = ref.watch(ascSessionProvider).user?.localityId;
  return ref
      .watch(mapLocalitiesProvider)
      .whenData(
        (items) => locality == null
            ? null
            : items.where((item) => item.id == locality).firstOrNull,
      );
});
