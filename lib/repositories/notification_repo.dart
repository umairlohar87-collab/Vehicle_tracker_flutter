import '../models/alert.dart';
import '../models/app_notification.dart';
import '../services/api_client.dart';

/// The notification feed is the backend's alerts on the user's vehicles.
class NotificationRepo {
  final _api = ApiClient.instance;

  Future<(List<AppNotification>, List<VehicleAlert>)> feed() async {
    final res = await _api.get('/api/notifications') as Map<String, dynamic>;
    final rows = (res['notifications'] as List).cast<Map<String, dynamic>>();
    return (
      rows.map(AppNotification.fromJson).toList(),
      rows.where((r) => r['vehicleId'] != null).map(VehicleAlert.fromJson).toList(),
    );
  }

  Future<void> markRead(String id) => _api.post('/api/notifications/$id/read');

  Future<void> markAllRead() => _api.post('/api/notifications/read-all');
}
