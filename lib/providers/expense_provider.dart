import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../repositories/expense_repo.dart';

class ExpenseProvider extends ChangeNotifier {
  final _repo = ExpenseRepo();

  List<Expense> items = [];

  Future<void> load() async {
    items = await _repo.list();
    notifyListeners();
  }

  Future<void> reload() => load();

  void clear() {
    items = [];
    notifyListeners();
  }

  Future<void> add(Expense e) async {
    await _repo.insert(e);
    await reload();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await reload();
  }
}
