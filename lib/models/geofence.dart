import '_json.dart';

/// A circular geofence on one vehicle.
class Geofence {
  final String? id;
  final String vehicleId;
  final String name;
  final double lat;
  final double lng;
  final int radiusMeters;
  final bool active;

  const Geofence({
    this.id,
    required this.vehicleId,
    required this.name,
    required this.lat,
    required this.lng,
    required this.radiusMeters,
    this.active = true,
  });

  factory Geofence.fromJson(Map<String, dynamic> m) => Geofence(
        id: m['id'] as String,
        vehicleId: m['vehicleId'] as String,
        name: m['name'] as String,
        lat: toDouble(m['lat']),
        lng: toDouble(m['lng']),
        radiusMeters: (m['radiusMeters'] as num).toInt(),
        active: (m['active'] as bool?) ?? true,
      );

  Map<String, Object?> toJson() => {
        'name': name,
        'lat': lat,
        'lng': lng,
        'radiusMeters': radiusMeters,
        'active': active,
      };
}

/// Latest position from GET /api/vehicles/:id/location.
class VehicleLocation {
  final double? lat;
  final double? lng;
  final double speed;
  final bool ignition;
  final DateTime? at;

  const VehicleLocation({this.lat, this.lng, this.speed = 0, this.ignition = false, this.at});

  bool get hasFix => lat != null && lng != null;

  factory VehicleLocation.fromJson(Map<String, dynamic> m) => VehicleLocation(
        lat: toDoubleOrNull(m['lat']),
        lng: toDoubleOrNull(m['lng']),
        speed: toDouble(m['speed']),
        ignition: (m['ignition'] as bool?) ?? false,
        at: parseDateOrNull(m['at']),
      );
}
