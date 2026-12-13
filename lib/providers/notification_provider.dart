import 'package:material_ui/material_ui.dart';

import '../models/alert.dart';
import '../models/app_notification.dart';
import '../models/user.dart';
import '../repositories/alert_repo.dart';
import '../repositories/notification_repo.dart';
import '../repositories/shared_vehicle_repo.dart';

/// In-app notifications, vehicle alerts and pending-invitation count.
class NotificationProvider extends ChangeNotifier {
  final _repo = NotificationRepo();
  final _alerts = AlertRepo();

  List<AppNotification> items = [];
  List<VehicleAlert> alerts = [];
  int pendingInvites = 0;

  AppUser? _user;
  List<int> _ids = [];

  int get unreadCount => items.where((n) => !n.isRead).length;

  Future<void> load(AppUser user, List<int> vehicleIds) async {
    _user = user;
    _ids = vehicleIds;
    final results = await Future.wait([
      _repo.listForUser(user.id),
      _alerts.listForVehicles(vehicleIds),
      SharedVehicleRepo().pendingFor(user.email),
    ]);
    items = results[0] as List<AppNotification>;
    alerts = results[1] as List<VehicleAlert>;
    pendingInvites = (results[2] as List).length;
    notifyListeners();
  }

  Future<void> reload() async {
    final u = _user;
    if (u != null) await load(u, _ids);
  }

  void clear() {
    items = [];
    alerts = [];
    pendingInvites = 0;
    _user = null;
    notifyListeners();
  }

  Future<void> markRead(AppNotification n) async {
    if (n.isRead || n.id == null) return;
    await _repo.markRead(n.id!);
    await reload();
  }

  Future<void> markAllRead() async {
    final u = _user;
    if (u == null) return;
    await _repo.markAllRead(u.id);
    await reload();
  }
}
