class Vehicle {
  final int? id;
  final int userId;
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
      );

  factory Vehicle.fromMap(Map<String, Object?> m) => Vehicle(
        id: m['id'] as int,
        userId: m['user_id'] as int,
        make: m['make'] as String,
        model: m['model'] as String,
        year: m['year'] as int,
        plate: m['plate'] as String,
        fuelType: m['fuel_type'] as String,
        odometer: (m['odometer'] as num).toDouble(),
        theftAlertEnabled: (m['theft_alert_enabled'] as int) == 1,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        sharedRole: m['shared_role'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'make': make,
        'model': model,
        'year': year,
        'plate': plate,
        'fuel_type': fuelType,
        'odometer': odometer,
        'theft_alert_enabled': theftAlertEnabled ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}
