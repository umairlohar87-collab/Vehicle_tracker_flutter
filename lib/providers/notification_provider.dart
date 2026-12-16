import 'package:material_ui/material_ui.dart';

import '../models/alert.dart';
import '../models/app_notification.dart';
import '../repositories/notification_repo.dart';
import '../repositories/shared_vehicle_repo.dart';

/// Notifications (backend alerts), vehicle alerts and pending-invitation count.
class NotificationProvider extends ChangeNotifier {
  final _repo = NotificationRepo();

  List<AppNotification> items = [];
  List<VehicleAlert> alerts = [];
  int pendingInvites = 0;

  int get unreadCount => items.where((n) => !n.isRead).length;

  Future<void> load() async {
    final results = await Future.wait([_repo.feed(), SharedVehicleRepo().pending()]);
    final (notifications, vehicleAlerts) = results[0] as (List<AppNotification>, List<VehicleAlert>);
    items = notifications;
    alerts = vehicleAlerts;
    pendingInvites = (results[1] as List).length;
    notifyListeners();
  }

  Future<void> reload() => load();

  void clear() {
    items = [];
    alerts = [];
    pendingInvites = 0;
    notifyListeners();
  }

  Future<void> markRead(AppNotification n) async {
    if (n.isRead || n.id == null) return;
    items = [for (final x in items) x.id == n.id ? x.markedRead() : x];
    notifyListeners();
    await _repo.markRead(n.id!);
  }

  Future<void> markAllRead() async {
    await _repo.markAllRead();
    await reload();
  }
}
