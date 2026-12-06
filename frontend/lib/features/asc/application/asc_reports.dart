import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/asc_models.dart';
import '../data/asc_repository.dart';
import 'asc_session.dart';

/// Signalements transmis par l'agent connecté.
///
/// Le périmètre est appliqué par le serveur à partir du jeton ; la localité
/// n'est envoyée que comme filtre.
final ascReportsProvider = FutureProvider<List<AscReport>>((ref) async {
  final user = ref.watch(ascSessionProvider).user;
  if (user == null) return const <AscReport>[];
  return ref
      .watch(ascReportsRepositoryProvider)
      .myReports(localityId: user.localityId);
}, retry: (_, _) => null);

/// Un signalement précis, pour sa fiche détaillée.
final ascReportProvider = FutureProvider.family<AscReport, String>(
  (ref, id) async => ref.watch(ascReportsRepositoryProvider).report(id),
  retry: (_, _) => null,
);
