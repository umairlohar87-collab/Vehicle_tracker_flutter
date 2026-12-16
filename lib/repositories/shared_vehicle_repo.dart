import '../models/shared_vehicle.dart';
import '../services/api_client.dart';

class SharesSnapshot {
  final List<SharedVehicle> byMe;
  final List<SharedVehicle> withMe;
  final List<SharedVehicle> pending;
  const SharesSnapshot(this.byMe, this.withMe, this.pending);
}

class SharedVehicleRepo {
  final _api = ApiClient.instance;

  /// Shares I created, accepted shares to me, and invitations waiting for me.
  Future<SharesSnapshot> load() async {
    final res = await _api.get('/api/shares') as Map<String, dynamic>;
    List<SharedVehicle> list(String key) =>
        [for (final s in res[key] as List) SharedVehicle.fromJson(s as Map<String, dynamic>)];
    return SharesSnapshot(list('byMe'), list('withMe'), list('pending'));
  }

  Future<List<SharedVehicle>> pending() async => (await load()).pending;

  /// Throws [ApiException] ALREADY_SHARED / SELF_SHARE / INVALID_PHONE.
  Future<void> invite({required String vehicleId, required String phone, required String role}) =>
      _api.post('/api/shares', {'vehicleId': vehicleId, 'phone': phone, 'role': role});

  Future<void> respond(String id, {required bool accept}) =>
      _api.post('/api/shares/$id/respond', {'accept': accept});

  /// Owner revokes, or recipient leaves.
  Future<void> delete(String id) => _api.delete('/api/shares/$id');
}
