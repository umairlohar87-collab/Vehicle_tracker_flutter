import 'package:material_ui/material_ui.dart';

import '../models/refueling.dart';
import '../repositories/refueling_repo.dart';

class RefuelingProvider extends ChangeNotifier {
  final _repo = RefuelingRepo();

  List<Refueling> items = [];

  Future<void> load() async {
    items = await _repo.list();
    notifyListeners();
  }

  Future<void> reload() => load();

  void clear() {
    items = [];
    notifyListeners();
  }

  /// Caller should also reload vehicles (odometer may have changed).
  Future<void> add(Refueling r) async {
    await _repo.insert(r);
    await reload();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await reload();
  }

  /// Latest odometer reading recorded for a vehicle, if any.
  double? lastOdometer(String vehicleId) {
    final list = items.where((r) => r.vehicleId == vehicleId);
    if (list.isEmpty) return null;
    return list.map((r) => r.odometer).reduce((a, b) => a > b ? a : b);
  }
}
