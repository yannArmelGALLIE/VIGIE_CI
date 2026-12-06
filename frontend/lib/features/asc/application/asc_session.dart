import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/network/auth_token.dart';
import '../data/asc_models.dart';
import '../data/asc_repository.dart';

/// État de la session professionnelle.
///
/// Elle vit en mémoire : fermer l'application déconnecte l'agent, comme le
/// conseille le contrat d'authentification pour le prototype. Le mobile ne
/// décide d'aucun droit : il garde le jeton et le profil renvoyés par le
/// serveur, qui reste seul juge des permissions.
class AscSessionState {
  const AscSessionState({this.user, this.busy = false, this.error});

  final AscUser? user;
  final bool busy;
  final String? error;

  bool get connected => user != null;

  AscSessionState copyWith({
    AscUser? user,
    bool? busy,
    String? error,
    bool clearError = false,
    bool clearUser = false,
  }) => AscSessionState(
    user: clearUser ? null : (user ?? this.user),
    busy: busy ?? this.busy,
    error: clearError ? null : (error ?? this.error),
  );
}

class AscSession extends Notifier<AscSessionState> {
  @override
  AscSessionState build() {
    // Le jeton peut être effacé par l'intercepteur sur un 401 : la session
    // se referme alors toute seule, avec un message explicite.
    ref.listen(authTokenProvider, (previous, next) {
      if (previous != null && next == null && state.connected) {
        state = const AscSessionState(
          error: 'Votre session a expiré. Connectez-vous de nouveau.',
        );
      }
    });
    return const AscSessionState();
  }

  /// Connecte l'agent. Renvoie vrai si la session est ouverte.
  Future<bool> login({
    required String username,
    required String password,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final credentials = await ref
          .read(authRepositoryProvider)
          .login(username: username, password: password);

      // L'espace mobile professionnel est réservé aux ASC. Un autre rôle
      // garde ses propres outils : on n'ouvre pas la session.
      if (!credentials.user.isAsc) {
        state = const AscSessionState(
          error:
              'Ce compte n\'est pas un compte d\'agent de santé '
              'communautaire.',
        );
        return false;
      }

      ref.read(authTokenProvider.notifier).write(credentials.accessToken);
      state = AscSessionState(user: credentials.user);
      return true;
    } on DioException catch (exception) {
      state = AscSessionState(error: _message(exception));
      return false;
    } on Object {
      state = const AscSessionState(error: 'Connexion impossible. Réessayez.');
      return false;
    }
  }

  /// Ferme la session : le jeton est effacé immédiatement.
  void logout() {
    ref.read(authTokenProvider.notifier).write(null);
    state = const AscSessionState();
  }

  /// À appeler quand le serveur répond 401 pendant la session.
  void expire() {
    ref.read(authTokenProvider.notifier).write(null);
    state = const AscSessionState(
      error: 'Votre session a expiré. Connectez-vous de nouveau.',
    );
  }

  static String _message(DioException exception) =>
      switch (exception.response?.statusCode) {
        401 => 'Identifiant ou mot de passe incorrect.',
        403 => 'Ce compte n\'a pas accès à l\'espace agent.',
        null => 'Pas de connexion au service. Vérifiez le réseau.',
        // Au-delà, le service écrit lui-même ce qui ne va pas.
        _ =>
          ApiError.serverMessage(exception) ?? 'Connexion impossible. Réessayez.',
      };
}

final ascSessionProvider = NotifierProvider<AscSession, AscSessionState>(
  AscSession.new,
);
