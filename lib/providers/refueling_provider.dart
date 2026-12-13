import 'package:material_ui/material_ui.dart';

import '../models/refueling.dart';
import '../repositories/refueling_repo.dart';

class RefuelingProvider extends ChangeNotifier {
  final _repo = RefuelingRepo();

  List<Refueling> items = [];
  List<int> _ids = [];

  Future<void> load(List<int> vehicleIds) async {
    _ids = vehicleIds;
    items = await _repo.listForVehicles(vehicleIds);
    notifyListeners();
  }

  Future<void> reload() => load(_ids);

  void clear() {
    items = [];
    _ids = [];
    notifyListeners();
  }

  /// Caller should also reload vehicles (odometer may have changed).
  Future<void> add(Refueling r) async {
    await _repo.insert(r);
    await reload();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    await reload();
  }

  /// Latest odometer reading recorded for a vehicle, if any.
  double? lastOdometer(int vehicleId) {
    final list = items.where((r) => r.vehicleId == vehicleId);
    if (list.isEmpty) return null;
    return list.map((r) => r.odometer).reduce((a, b) => a > b ? a : b);
  }
}
