/// Où en est un signalement enregistré sur l'appareil.
enum PendingStatus {
  /// En attente d'envoi.
  pending,

  /// Transmission en cours : empêche qu'un deuxième envoi parte en même
  /// temps pour le même signalement.
  syncing,

  /// Accepté par le serveur, qui a renvoyé son identifiant.
  synced,

  /// Refusé par le serveur pour une raison qui ne se résoudra pas toute
  /// seule : il faut une intervention.
  failed;

  static PendingStatus parse(Object? value) => switch (value) {
    'syncing' => PendingStatus.syncing,
    'synced' => PendingStatus.synced,
    'failed' => PendingStatus.failed,
    _ => PendingStatus.pending,
  };
}

/// Signalement saisi sur l'appareil, en attente de transmission.
///
/// Il garde le corps exact de la requête `POST /reports` : le jour où il
/// part, rien n'est recalculé, et surtout aucun niveau de vigilance n'est
/// décidé localement — c'est le serveur qui répond.
class PendingReport {
  const PendingReport({
    required this.localId,
    required this.createdAt,
    required this.payload,
    required this.ownerId,
    required this.ownerUsername,
    this.status = PendingStatus.pending,
    this.attempts = 0,
    this.lastError,
    this.serverId,
    this.syncedAt,
    this.syndromeId,
  });

  /// Identifiant tiré sur l'appareil. Sert aussi de clé d'idempotence
  /// envoyée au serveur, pour qu'un renvoi ne crée pas un doublon.
  final String localId;

  /// Date de saisie, pas d'envoi.
  final DateTime createdAt;

  /// Corps de `POST /reports`, tel qu'il partira.
  final Map<String, dynamic> payload;

  /// Compte qui a saisi le signalement : il ne partira jamais sous un autre.
  final String ownerId;
  final String ownerUsername;

  final PendingStatus status;
  final int attempts;
  final String? lastError;
  final String? serverId;
  final DateTime? syncedAt;

  /// Recopié du corps pour l'affichage, sans le relire à chaque fois.
  final String? syndromeId;

  bool get isWaiting =>
      status == PendingStatus.pending || status == PendingStatus.syncing;

  /// Attente avant un nouvel essai : 30 s, 1 min, 2 min… plafonnée à 10 min.
  Duration get backoff {
    if (attempts <= 0) return Duration.zero;
    final seconds = 30 * (1 << (attempts - 1).clamp(0, 5));
    return Duration(seconds: seconds > 600 ? 600 : seconds);
  }

  PendingReport copyWith({
    PendingStatus? status,
    int? attempts,
    String? lastError,
    bool clearError = false,
    String? serverId,
    DateTime? syncedAt,
  }) => PendingReport(
    localId: localId,
    createdAt: createdAt,
    payload: payload,
    ownerId: ownerId,
    ownerUsername: ownerUsername,
    syndromeId: syndromeId,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    lastError: clearError ? null : (lastError ?? this.lastError),
    serverId: serverId ?? this.serverId,
    syncedAt: syncedAt ?? this.syncedAt,
  );

  Map<String, dynamic> toJson() => {
    'local_id': localId,
    'created_at': createdAt.toIso8601String(),
    'payload': payload,
    'owner_id': ownerId,
    'owner_username': ownerUsername,
    'status': status.name,
    'attempts': attempts,
    if (lastError != null) 'last_error': lastError,
    if (serverId != null) 'server_id': serverId,
    if (syncedAt != null) 'synced_at': syncedAt!.toIso8601String(),
    if (syndromeId != null) 'syndrome_id': syndromeId,
  };

  static PendingReport? fromJson(Map<String, dynamic> json) {
    final localId = json['local_id'];
    final payload = json['payload'];
    final ownerId = json['owner_id'];
    if (localId is! String || payload is! Map<String, dynamic>) return null;

    return PendingReport(
      localId: localId,
      createdAt:
          DateTime.tryParse('${json['created_at']}') ?? DateTime.now(),
      payload: payload,
      ownerId: ownerId is String ? ownerId : '',
      ownerUsername: json['owner_username'] is String
          ? json['owner_username'] as String
          : '',
      // Une transmission interrompue par la fermeture de l'application
      // repart en attente : elle n'est pas perdue, et elle n'est pas
      // considérée comme envoyée.
      status: PendingStatus.parse(json['status']) == PendingStatus.syncing
          ? PendingStatus.pending
          : PendingStatus.parse(json['status']),
      attempts: json['attempts'] is int ? json['attempts'] as int : 0,
      lastError: json['last_error'] is String
          ? json['last_error'] as String
          : null,
      serverId: json['server_id'] is String
          ? json['server_id'] as String
          : null,
      syncedAt: json['synced_at'] is String
          ? DateTime.tryParse(json['synced_at'] as String)
          : null,
      syndromeId: json['syndrome_id'] is String
          ? json['syndrome_id'] as String
          : null,
    );
  }
}
