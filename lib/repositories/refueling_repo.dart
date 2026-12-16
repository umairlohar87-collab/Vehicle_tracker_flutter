import '../models/refueling.dart';
import '../services/api_client.dart';

class RefuelingRepo {
  final _api = ApiClient.instance;

  /// All refuelings on the user's vehicles, newest first, each annotated with
  /// the distance driven since the previous fill-up of the same vehicle.
  Future<List<Refueling>> list() async {
    final res = await _api.get('/api/refuelings') as Map<String, dynamic>;
    final raw = [for (final r in res['refuelings'] as List) Refueling.fromJson(r as Map<String, dynamic>)]
      ..sort((a, b) {
        final byOdo = a.odometer.compareTo(b.odometer);
        return byOdo != 0 ? byOdo : a.date.compareTo(b.date);
      });
    final lastOdo = <String, double>{};
    final annotated = <Refueling>[];
    for (final r in raw) {
      final prev = lastOdo[r.vehicleId];
      annotated.add(r.withDistance(prev == null ? null : r.odometer - prev));
      lastOdo[r.vehicleId] = r.odometer;
    }
    annotated.sort((a, b) => b.date.compareTo(a.date));
    return annotated;
  }

  /// The backend also raises the vehicle odometer if this reading is higher.
  Future<void> insert(Refueling r) => _api.post('/api/refuelings', r.toJson());

  Future<void> delete(String id) => _api.delete('/api/refuelings/$id');
}
