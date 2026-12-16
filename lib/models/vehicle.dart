import '_json.dart';

class Vehicle {
  final String? id;
  final String userId;
  final String make;
  final String model;
  final int year;
  final String plate;
  final String fuelType;
  final double odometer;
  final bool theftAlertEnabled;
  final DateTime createdAt;

  /// Set when this vehicle belongs to someone else and was shared with the
  /// current user ('viewer' or 'editor'). Null for vehicles the user owns.
  final String? sharedRole;

  /// Last GPS fix reported by the tracker (or the simulator), if any.
  final double? lastLat;
  final double? lastLng;
  final DateTime? lastLocationAt;

  const Vehicle({
    this.id,
    required this.userId,
    required this.make,
    required this.model,
    required this.year,
    required this.plate,
    required this.fuelType,
    required this.odometer,
    this.theftAlertEnabled = false,
    required this.createdAt,
    this.sharedRole,
    this.lastLat,
    this.lastLng,
    this.lastLocationAt,
  });

  String get name => '$make $model';
  bool get isOwned => sharedRole == null;
  bool get canEdit => sharedRole == null || sharedRole == 'editor';

  Vehicle copyWith({double? odometer, bool? theftAlertEnabled}) => Vehicle(
        id: id,
        userId: userId,
        make: make,
        model: model,
        year: year,
        plate: plate,
        fuelType: fuelType,
        odometer: odometer ?? this.odometer,
        theftAlertEnabled: theftAlertEnabled ?? this.theftAlertEnabled,
        createdAt: createdAt,
        sharedRole: sharedRole,
        lastLat: lastLat,
        lastLng: lastLng,
        lastLocationAt: lastLocationAt,
      );

  factory Vehicle.fromJson(Map<String, dynamic> m) {
    final loc = m['lastLocation'] as Map<String, dynamic>?;
    return Vehicle(
      id: m['id'] as String,
      userId: (m['ownerId'] as String?) ?? '',
      make: (m['make'] as String?) ?? '',
      model: (m['model'] as String?) ?? '',
      year: (m['year'] as num?)?.toInt() ?? 0,
      plate: m['plate'] as String,
      fuelType: (m['fuelType'] as String?) ?? 'Petrol',
      odometer: toDouble(m['odometer']),
      theftAlertEnabled: (m['theftAlertEnabled'] as bool?) ?? false,
      createdAt: parseDate(m['createdAt']),
      sharedRole: m['sharedRole'] as String?,
      lastLat: toDoubleOrNull(loc?['lat']),
      lastLng: toDoubleOrNull(loc?['lng']),
      lastLocationAt: parseDateOrNull(loc?['at']),
    );
  }

  /// Body for POST /api/vehicles and PATCH /api/vehicles/:id.
  Map<String, Object?> toJson() => {
        'make': make,
        'model': model,
        'year': year,
        'plate': plate,
        'fuelType': fuelType,
        'odometer': odometer,
      };
}
