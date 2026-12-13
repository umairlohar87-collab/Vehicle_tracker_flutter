import '../db/database_helper.dart';
import '../models/expense.dart';
import '_sql.dart';

class ExpenseRepo {
  Future<List<Expense>> listForVehicles(List<int> vehicleIds) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query('expenses',
        where: 'vehicle_id IN ${inPlaceholders(vehicleIds)}',
        whereArgs: vehicleIds,
        orderBy: 'date DESC');
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> insert(Expense e) async {
    final db = await DatabaseHelper.instance.db;
    return db.insert('expenses', e.toMap());
  }

  Future<void> delete(int id) async {
    final db = await DatabaseHelper.instance.db;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }
}
