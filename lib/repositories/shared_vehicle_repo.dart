import '../db/database_helper.dart';
import '../models/shared_vehicle.dart';

class SharedVehicleRepo {
  static const _select = '''
    SELECT s.*, v.make || ' ' || v.model AS vehicle_name, v.plate AS plate, u.name AS owner_name
    FROM shared_vehicles s
    JOIN vehicles v ON v.id = s.vehicle_id
    JOIN users u ON u.id = s.owner_id
  ''';

  /// Shares the user created for their own vehicles.
  Future<List<SharedVehicle>> listOwnedBy(int ownerId) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.rawQuery('$_select WHERE s.owner_id = ? ORDER BY s.created_at DESC', [ownerId]);
    return rows.map(SharedVehicle.fromMap).toList();
  }

  /// Accepted shares where the user is the recipient.
  Future<List<SharedVehicle>> listSharedWith(String email) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.rawQuery(
      "$_select WHERE s.shared_with_email = ? COLLATE NOCASE AND s.status = 'accepted' ORDER BY s.created_at DESC",
      [email],
    );
    return rows.map(SharedVehicle.fromMap).toList();
  }

  Future<List<SharedVehicle>> pendingFor(String email) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.rawQuery(
      "$_select WHERE s.shared_with_email = ? COLLATE NOCASE AND s.status = 'pending' ORDER BY s.created_at DESC",
      [email],
    );
    return rows.map(SharedVehicle.fromMap).toList();
  }

  Future<bool> existsActive(int vehicleId, String email) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query('shared_vehicles',
        where: "vehicle_id = ? AND shared_with_email = ? COLLATE NOCASE AND status IN ('pending','accepted')",
        whereArgs: [vehicleId, email.trim()],
        limit: 1);
    return rows.isNotEmpty;
  }

  Future<int> insert(SharedVehicle s) async {
    final db = await DatabaseHelper.instance.db;
    return db.insert('shared_vehicles', s.toMap());
  }

  Future<void> setStatus(int id, String status) async {
    final db = await DatabaseHelper.instance.db;
    await db.update('shared_vehicles', {'status': status}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(int id) async {
    final db = await DatabaseHelper.instance.db;
    await db.delete('shared_vehicles', where: 'id = ?', whereArgs: [id]);
  }
}
