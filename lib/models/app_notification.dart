import '_json.dart';

/// One row of the Notification screen. Backed by a backend alert
/// (GET /api/notifications); read state is stored on the server.
class AppNotification {
  final String? id;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  /// Backend AlertKind, when the notification came from an alert.
  final String? kind;
  final String? vehicleId;

  const AppNotification({
    this.id,
    required this.title,
    required this.body,
    this.isRead = false,
    required this.createdAt,
    this.kind,
    this.vehicleId,
  });

  AppNotification markedRead() => AppNotification(
        id: id,
        title: title,
        body: body,
        isRead: true,
        createdAt: createdAt,
        kind: kind,
        vehicleId: vehicleId,
      );

  factory AppNotification.fromJson(Map<String, dynamic> m) => AppNotification(
        id: m['id'] as String,
        title: m['title'] as String,
        body: m['message'] as String,
        isRead: (m['isRead'] as bool?) ?? false,
        createdAt: parseDate(m['createdAt']),
        kind: m['kind'] as String?,
        vehicleId: m['vehicleId'] as String?,
      );
}
