import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Jeton professionnel de la session en cours, gardé en mémoire seulement.
///
/// Le contrat d'authentification conseille explicitement ce choix pour le
/// prototype : rien n'est écrit sur le disque, la fermeture de l'application
/// déconnecte l'agent.
class AuthToken extends Notifier<String?> {
  @override
  String? build() => null;

  void write(String? token) => state = token;
}

final authTokenProvider = NotifierProvider<AuthToken, String?>(AuthToken.new);
