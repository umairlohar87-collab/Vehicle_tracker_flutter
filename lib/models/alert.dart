class VehicleAlert {
  final int? id;
  final int vehicleId;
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

  factory VehicleAlert.fromMap(Map<String, Object?> m) => VehicleAlert(
        id: m['id'] as int,
        vehicleId: m['vehicle_id'] as int,
        type: m['type'] as String,
        message: m['message'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        vehicleName: m['vehicle_name'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'vehicle_id': vehicleId,
        'type': type,
        'message': message,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}
