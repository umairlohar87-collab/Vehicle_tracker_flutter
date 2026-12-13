import '../db/database_helper.dart';
import '../models/reminder.dart';
import '_sql.dart';

class ReminderRepo {
  Future<List<Reminder>> listForVehicles(List<int> vehicleIds) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query('reminders',
        where: 'vehicle_id IN ${inPlaceholders(vehicleIds)}',
        whereArgs: vehicleIds,
        orderBy: 'is_done ASC, COALESCE(due_date, 9223372036854775807) ASC, due_odometer ASC');
    return rows.map(Reminder.fromMap).toList();
  }

  Future<int> insert(Reminder r) async {
    final db = await DatabaseHelper.instance.db;
    return db.insert('reminders', r.toMap());
  }

  Future<void> setDone(int id, bool done) async {
    final db = await DatabaseHelper.instance.db;
    await db.update('reminders', {'is_done': done ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(int id) async {
    final db = await DatabaseHelper.instance.db;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }
}
