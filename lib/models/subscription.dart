class Subscription {
  final int? id;
  final int userId;
  final String plan; // free | premium
  final String status; // active | expired
  final DateTime startedAt;
  final DateTime? expiresAt;

  const Subscription({
    this.id,
    required this.userId,
    required this.plan,
    required this.status,
    required this.startedAt,
    this.expiresAt,
  });

  bool get isPremium => plan == 'premium' && status == 'active';

  factory Subscription.fromMap(Map<String, Object?> m) => Subscription(
        id: m['id'] as int,
        userId: m['user_id'] as int,
        plan: m['plan'] as String,
        status: m['status'] as String,
        startedAt: DateTime.fromMillisecondsSinceEpoch(m['started_at'] as int),
        expiresAt: m['expires_at'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(m['expires_at'] as int),
      );
}
