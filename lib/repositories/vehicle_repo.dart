import '../db/database_helper.dart';
import '../models/user.dart';
import '../models/vehicle.dart';

class VehicleRepo {
  /// Vehicles the user owns plus vehicles shared with them and accepted.
  Future<List<Vehicle>> listForUser(AppUser user) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.rawQuery('''
      SELECT v.*, NULL AS shared_role FROM vehicles v WHERE v.user_id = ?
      UNION ALL
      SELECT v.*, s.role AS shared_role FROM vehicles v
        JOIN shared_vehicles s ON s.vehicle_id = v.id
        WHERE s.shared_with_email = ? COLLATE NOCASE AND s.status = 'accepted' AND v.user_id != ?
      ORDER BY created_at ASC
    ''', [user.id, user.email, user.id]);
    return rows.map(Vehicle.fromMap).toList();
  }

  Future<int> insert(Vehicle v) async {
    final db = await DatabaseHelper.instance.db;
    return db.insert('vehicles', v.toMap());
  }

  Future<void> update(Vehicle v) async {
    final db = await DatabaseHelper.instance.db;
    final map = v.toMap()..remove('id')..remove('user_id')..remove('created_at');
    await db.update('vehicles', map, where: 'id = ?', whereArgs: [v.id]);
  }

  Future<void> delete(int id) async {
    final db = await DatabaseHelper.instance.db;
    await db.delete('vehicles', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setTheftAlert(int id, bool enabled) async {
    final db = await DatabaseHelper.instance.db;
    final n = await db.update('vehicles', {'theft_alert_enabled': enabled ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
    if (n != 1) throw StateError('Vehicle not found');
  }
}
