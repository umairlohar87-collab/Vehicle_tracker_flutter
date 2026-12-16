import '../models/geofence.dart';
import '../services/api_client.dart';

class GeofenceRepo {
  final _api = ApiClient.instance;

  Future<List<Geofence>> forVehicle(String vehicleId) async {
    final res = await _api.get('/api/vehicles/$vehicleId/geofences') as Map<String, dynamic>;
    return [for (final g in res['geofences'] as List) Geofence.fromJson(g as Map<String, dynamic>)];
  }

  Future<void> create(Geofence g) => _api.post('/api/vehicles/${g.vehicleId}/geofences', g.toJson());

  Future<void> update(Geofence g) => _api.patch('/api/geofences/${g.id}', g.toJson());

  Future<void> setActive(String id, bool active) => _api.patch('/api/geofences/$id', {'active': active});

  Future<void> delete(String id) => _api.delete('/api/geofences/$id');

  Future<VehicleLocation> location(String vehicleId) async {
    final res = await _api.get('/api/vehicles/$vehicleId/location') as Map<String, dynamic>;
    return VehicleLocation.fromJson(res);
  }
}
