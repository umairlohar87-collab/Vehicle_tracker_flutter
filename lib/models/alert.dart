import '_json.dart';

class VehicleAlert {
  final String? id;
  final String vehicleId;

  /// Backend AlertKind, e.g. IGNITION_ON, GEOFENCE_EXIT.
  final String type;
  final String message;
  final DateTime createdAt;

  /// Joined from vehicles for display.
  final String? vehicleName;

  const VehicleAlert({
    this.id,
    required this.vehicleId,
    required this.type,
    required this.message,
    required this.createdAt,
    this.vehicleName,
  });

  /// From an item of GET /api/notifications.
  factory VehicleAlert.fromJson(Map<String, dynamic> m) => VehicleAlert(
        id: m['id'] as String,
        vehicleId: (m['vehicleId'] as String?) ?? '',
        type: m['kind'] as String,
        message: m['message'] as String,
        createdAt: parseDate(m['createdAt']),
        vehicleName: m['vehicleName'] as String?,
      );
}
