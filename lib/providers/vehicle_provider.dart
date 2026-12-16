import 'package:material_ui/material_ui.dart';

import '../models/vehicle.dart';
import '../repositories/vehicle_repo.dart';

class VehicleProvider extends ChangeNotifier {
  final _repo = VehicleRepo();

  List<Vehicle> vehicles = [];
  bool loading = false;

  List<String> get ids => vehicles.map((v) => v.id!).toList();
  Map<String, Vehicle> get byId => {for (final v in vehicles) v.id!: v};
  List<Vehicle> get owned => vehicles.where((v) => v.isOwned).toList();
  Vehicle? find(String? id) => id == null ? null : byId[id];

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      vehicles = await _repo.list();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void clear() {
    vehicles = [];
    notifyListeners();
  }

  Future<void> add(Vehicle v) async {
    await _repo.insert(v);
    await load();
  }

  Future<void> update(Vehicle v) async {
    await _repo.update(v);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }

  /// Optimistic toggle: UI flips immediately, rolls back if the write fails.
  Future<bool> setTheftAlert(String id, bool enabled) async {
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

  /// Demo: the backend records an IGNITION_ON alert and sends the FCM push,
  /// exactly as for a real C32 ignition packet.
  Future<void> simulateIgnition(Vehicle v) => _repo.simulateIgnition(v.id!);

  /// Demo: moves the vehicle so the backend evaluates its geofences.
  Future<void> simulateLocation(Vehicle v, double lat, double lng) async {
    await _repo.simulateLocation(v.id!, lat: lat, lng: lng);
    await load();
  }
}
