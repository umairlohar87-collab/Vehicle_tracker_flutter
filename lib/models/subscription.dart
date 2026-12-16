import '_json.dart';

class Subscription {
  final String? id;
  final String userId;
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

  factory Subscription.fromJson(Map<String, dynamic> m) => Subscription(
        id: m['id'] as String,
        userId: m['userId'] as String,
        plan: m['plan'] as String,
        status: m['status'] as String,
        startedAt: parseDate(m['startedAt']),
        expiresAt: parseDateOrNull(m['expiresAt']),
      );
}
