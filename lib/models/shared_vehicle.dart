class SharedVehicle {
  final int? id;
  final int vehicleId;
  final int ownerId;
  final String sharedWithEmail;
  final String role;
  final String status; // pending | accepted | rejected
  final DateTime createdAt;

  // Joined display fields.
  final String? vehicleName;
  final String? plate;
  final String? ownerName;

  const SharedVehicle({
    this.id,
    required this.vehicleId,
    required this.ownerId,
    required this.sharedWithEmail,
    required this.role,
    required this.status,
    required this.createdAt,
    this.vehicleName,
    this.plate,
    this.ownerName,
  });

  factory SharedVehicle.fromMap(Map<String, Object?> m) => SharedVehicle(
        id: m['id'] as int,
        vehicleId: m['vehicle_id'] as int,
        ownerId: m['owner_id'] as int,
        sharedWithEmail: m['shared_with_email'] as String,
        role: m['role'] as String,
        status: m['status'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        vehicleName: m['vehicle_name'] as String?,
        plate: m['plate'] as String?,
        ownerName: m['owner_name'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'vehicle_id': vehicleId,
        'owner_id': ownerId,
        'shared_with_email': sharedWithEmail,
        'role': role,
        'status': status,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}
