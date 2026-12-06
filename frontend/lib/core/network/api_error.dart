import 'package:dio/dio.dart';

/// Lecture des erreurs renvoyées par les services.
///
/// Surveillance répond
/// `{"error": {"code": "FORBIDDEN", "message": "…", "details": []}}` ;
/// d'autres services renvoient `{"detail": "…"}`. On lit les deux formes, et
/// on ne montre jamais un corps brut à l'utilisateur.
abstract final class ApiError {
  /// Message écrit par le serveur, s'il y en a un de lisible.
  static String? serverMessage(Object? error) {
    if (error is! DioException) return null;
    final data = error.response?.data;
    if (data is! Map<String, dynamic>) return null;

    final wrapped = data['error'];
    if (wrapped is Map<String, dynamic> && wrapped['message'] is String) {
      return wrapped['message'] as String;
    }
    if (data['detail'] is String) return data['detail'] as String;
    if (data['message'] is String) return data['message'] as String;
    return null;
  }

  static int? statusOf(Object? error) =>
      error is DioException ? error.response?.statusCode : null;

  /// Message à afficher pour un envoi de signalement qui a échoué.
  ///
  /// Le service renvoie **503** lorsqu'il ne peut pas calculer l'orientation :
  /// dans ce cas, rien n'a été enregistré, il faut le dire clairement.
  static String submitFailure(Object? error) => switch (statusOf(error)) {
    503 =>
      'Le service d\'analyse est momentanément indisponible. '
          'Rien n\'a été enregistré : réessayez dans un instant.',
    422 =>
      'Le service a refusé ces informations. '
          'Vérifiez les réponses puis réessayez.',
    401 => 'Votre session a expiré. Reconnectez-vous puis réessayez.',
    403 => 'Ce compte n\'a pas le droit d\'envoyer ce signalement.',
    null => 'Pas de connexion. Rien n\'est perdu : réessayez.',
    _ => 'L\'envoi a échoué. Rien n\'est perdu : réessayez.',
  };

  /// Message à afficher pour une lecture (liste, fiche, messages).
  static String loadFailure(Object? error) => switch (statusOf(error)) {
    403 => 'Ces données ne sont pas accessibles avec votre compte.',
    404 => 'Ces données ne sont pas publiées par le service.',
    503 => 'Le service est momentanément indisponible.',
    null => 'Le service n\'a pas répondu. Vérifiez la connexion.',
    _ => 'Le service n\'a pas pu fournir ces données.',
  };
}
