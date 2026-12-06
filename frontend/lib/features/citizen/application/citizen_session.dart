import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/locality.dart';

/// Localité choisie par le citoyen. Elle est conservée en mémoire pour la
/// durée de la session, comme le prévoit le parcours de la maquette (la
/// localité est rappelée sur l'accueil, le signalement, la prévention et les
/// paramètres).
class SelectedLocality extends Notifier<Locality?> {
  @override
  Locality? build() => null;

  void select(Locality locality) => state = locality;
}

final selectedLocalityProvider = NotifierProvider<SelectedLocality, Locality?>(
  SelectedLocality.new,
);
