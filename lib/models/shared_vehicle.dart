import '_json.dart';

class SharedVehicle {
  final String? id;
  final String vehicleId;
  final String ownerId;

  /// Recipient's phone number, E.164 (+92XXXXXXXXXX).
  final String sharedWithPhone;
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
    required this.sharedWithPhone,
    required this.role,
    required this.status,
    required this.createdAt,
    this.vehicleName,
    this.plate,
    this.ownerName,
  });

  factory SharedVehicle.fromJson(Map<String, dynamic> m) => SharedVehicle(
        id: m['id'] as String,
        vehicleId: m['vehicleId'] as String,
        ownerId: m['ownerId'] as String,
        sharedWithPhone: m['sharedWithPhone'] as String,
        role: m['role'] as String,
        status: m['status'] as String,
        createdAt: parseDate(m['createdAt']),
        vehicleName: m['vehicleName'] as String?,
        plate: m['plate'] as String?,
        ownerName: m['ownerName'] as String?,
      );
}
