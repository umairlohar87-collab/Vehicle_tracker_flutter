import '../models/vehicle.dart';
import '../services/api_client.dart';

class VehicleRepo {
  final _api = ApiClient.instance;

  /// Vehicles the user owns plus vehicles shared with them and accepted.
  Future<List<Vehicle>> list() async {
    final res = await _api.get('/api/vehicles') as Map<String, dynamic>;
    return [for (final v in res['vehicles'] as List) Vehicle.fromJson(v as Map<String, dynamic>)];
  }

  Future<String> insert(Vehicle v) async {
    final res = await _api.post('/api/vehicles', v.toJson()) as Map<String, dynamic>;
    return (res['vehicle'] as Map<String, dynamic>)['id'] as String;
  }

  Future<void> update(Vehicle v) => _api.patch('/api/vehicles/${v.id}', v.toJson());

  Future<void> delete(String id) => _api.delete('/api/vehicles/$id');

  Future<void> setTheftAlert(String id, bool enabled) =>
      _api.patch('/api/vehicles/$id/theft-alert', {'enabled': enabled});

  /// Dev/demo: the backend records an IGNITION_ON alert and sends the push.
  Future<void> simulateIgnition(String id) => _api.post('/api/vehicles/$id/simulate-ignition');

  /// Dev/demo: moves the vehicle; the backend evaluates geofences.
  Future<void> simulateLocation(String id, {required double lat, required double lng, bool? ignition}) =>
      _api.post('/api/vehicles/$id/simulate-location', {
        'lat': lat,
        'lng': lng,
        'ignition': ?ignition,
      });
}
