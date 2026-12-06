abstract final class ApiConfig {
  /// Service Auth : connexion de l'agent et référentiels publics
  /// (syndromes, localités, districts).
  static const authBaseUrl = String.fromEnvironment(
    'AUTH_API_BASE_URL',
    defaultValue: 'https://vigie-ci.onrender.com/api/v1',
  );

  /// Service Surveillance : tout ce qui est écrit en base — signalements,
  /// règles d'orientation, messages de prévention.
  static const surveillanceBaseUrl = String.fromEnvironment(
    'SURVEILLANCE_API_BASE_URL',
    defaultValue: 'https://vigie-ci-1.onrender.com/api/v1',
  );

  /// Numéro des secours, à fournir au lancement une fois validé par
  /// l'autorité sanitaire : il n'est pas écrit dans le code.
  ///
  ///     flutter run --dart-define=VIGIE_EMERGENCY_NUMBER=...
  static const emergencyNumber = String.fromEnvironment(
    'VIGIE_EMERGENCY_NUMBER',
  );
}
