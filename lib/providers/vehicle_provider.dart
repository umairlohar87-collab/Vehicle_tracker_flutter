import 'package:material_ui/material_ui.dart';

import '../models/alert.dart';
import '../models/app_notification.dart';
import '../models/user.dart';
import '../models/vehicle.dart';
import '../repositories/alert_repo.dart';
import '../repositories/notification_repo.dart';
import '../repositories/vehicle_repo.dart';
import '../services/notification_service.dart';

class VehicleProvider extends ChangeNotifier {
  final _repo = VehicleRepo();

  List<Vehicle> vehicles = [];
  bool loading = false;

  List<int> get ids => vehicles.map((v) => v.id!).toList();
  Map<int, Vehicle> get byId => {for (final v in vehicles) v.id!: v};
  List<Vehicle> get owned => vehicles.where((v) => v.isOwned).toList();
  Vehicle? find(int? id) => id == null ? null : byId[id];

  Future<void> load(AppUser user) async {
    loading = true;
    notifyListeners();
    vehicles = await _repo.listForUser(user);
    loading = false;
    notifyListeners();
  }

  void clear() {
    vehicles = [];
    notifyListeners();
  }

  Future<void> add(Vehicle v, AppUser user) async {
    await _repo.insert(v);
    await load(user);
  }

  Future<void> update(Vehicle v, AppUser user) async {
    await _repo.update(v);
    await load(user);
  }

  Future<void> delete(int id, AppUser user) async {
    await _repo.delete(id);
    await load(user);
  }

  /// Optimistic toggle: UI flips immediately, rolls back if the write fails.
  Future<bool> setTheftAlert(int id, bool enabled) async {
    final i = vehicles.indexWhere((v) => v.id == id);
    if (i < 0) return false;
    final previous = vehicles[i];
    vehicles = [...vehicles]..[i] = previous.copyWith(theftAlertEnabled: enabled);
    notifyListeners();
    try {
      await _repo.setTheftAlert(id, enabled);
      return true;
    } catch (_) {
      final j = vehicles.indexWhere((v) => v.id == id);
      if (j >= 0) vehicles = [...vehicles]..[j] = previous;
      notifyListeners();
      return false;
    }
  }

  /// Demo: records an IGNITION_ON alert + notification and fires a local
  /// notification on the device.
  Future<void> simulateIgnition(Vehicle v, AppUser user) async {
    final now = DateTime.now();
    final alertId = await AlertRepo().insert(VehicleAlert(
      vehicleId: v.id!,
      type: 'IGNITION_ON',
      message: '${v.name} (${v.plate}) ignition turned on.',
      createdAt: now,
    ));
    const title = '⚠️ Vehicle Started';
    final body = 'Your ${v.make} ${v.model} was started.';
    await NotificationRepo().insert(AppNotification(
      userId: user.id,
      title: title,
      body: body,
      createdAt: now,
    ));
    await NotificationService.showAlert(id: alertId, title: title, body: body);
  }
}
