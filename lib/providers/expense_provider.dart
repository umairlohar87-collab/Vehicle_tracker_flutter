import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../repositories/expense_repo.dart';

class ExpenseProvider extends ChangeNotifier {
  final _repo = ExpenseRepo();

  List<Expense> items = [];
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

  Future<void> add(Expense e) async {
    await _repo.insert(e);
    await reload();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    await reload();
  }
}
