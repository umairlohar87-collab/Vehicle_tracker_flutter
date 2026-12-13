import '../db/database_helper.dart';
import '../models/alert.dart';
import '_sql.dart';

class AlertRepo {
  Future<List<VehicleAlert>> listForVehicles(List<int> vehicleIds, {int? limit}) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.rawQuery('''
      SELECT a.*, v.make || ' ' || v.model AS vehicle_name
      FROM alerts a JOIN vehicles v ON v.id = a.vehicle_id
      WHERE a.vehicle_id IN ${inPlaceholders(vehicleIds)}
      ORDER BY a.created_at DESC
      ${limit != null ? 'LIMIT $limit' : ''}
    ''', vehicleIds);
    return rows.map(VehicleAlert.fromMap).toList();
  }

  Future<int> insert(VehicleAlert a) async {
    final db = await DatabaseHelper.instance.db;
    return db.insert('alerts', a.toMap());
  }
}
