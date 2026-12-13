import '../db/database_helper.dart';
import '../models/refueling.dart';
import '_sql.dart';

class RefuelingRepo {
  /// All refuelings for [vehicleIds], newest first, each annotated with the
  /// distance driven since the previous fill-up of the same vehicle.
  Future<List<Refueling>> listForVehicles(List<int> vehicleIds) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query('refuelings',
        where: 'vehicle_id IN ${inPlaceholders(vehicleIds)}',
        whereArgs: vehicleIds,
        orderBy: 'odometer ASC, date ASC');
    final raw = rows.map(Refueling.fromMap).toList();
    final lastOdo = <int, double>{};
    final annotated = <Refueling>[];
    for (final r in raw) {
      final prev = lastOdo[r.vehicleId];
      annotated.add(r.withDistance(prev == null ? null : r.odometer - prev));
      lastOdo[r.vehicleId] = r.odometer;
    }
    annotated.sort((a, b) => b.date.compareTo(a.date));
    return annotated;
  }

  /// Inserts the refueling and raises the vehicle odometer if this reading is
  /// higher than the stored one.
  Future<int> insert(Refueling r) async {
    final db = await DatabaseHelper.instance.db;
    return db.transaction((txn) async {
      final id = await txn.insert('refuelings', r.toMap());
      await txn.rawUpdate(
        'UPDATE vehicles SET odometer = MAX(odometer, ?) WHERE id = ?',
        [r.odometer, r.vehicleId],
      );
      return id;
    });
  }

  Future<void> delete(int id) async {
    final db = await DatabaseHelper.instance.db;
    await db.delete('refuelings', where: 'id = ?', whereArgs: [id]);
  }
}
