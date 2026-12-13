class Refueling {
  final int? id;
  final int vehicleId;
  final DateTime date;
  final double liters;
  final double pricePerLiter;
  final double totalCost;
  final double odometer;
  final String station;

  /// Computed: km driven since the previous fill-up of the same vehicle.
  final double? distanceSincePrevious;

  const Refueling({
    this.id,
    required this.vehicleId,
    required this.date,
    required this.liters,
    required this.pricePerLiter,
    required this.totalCost,
    required this.odometer,
    required this.station,
    this.distanceSincePrevious,
  });

  /// Fuel economy in km per liter, based on distance since previous fill.
  double? get kmPerLiter {
    final d = distanceSincePrevious;
    if (d == null || d <= 0 || liters <= 0) return null;
    return d / liters;
  }

  Refueling withDistance(double? d) => Refueling(
        id: id,
        vehicleId: vehicleId,
        date: date,
        liters: liters,
        pricePerLiter: pricePerLiter,
        totalCost: totalCost,
        odometer: odometer,
        station: station,
        distanceSincePrevious: d,
      );

  factory Refueling.fromMap(Map<String, Object?> m) => Refueling(
        id: m['id'] as int,
        vehicleId: m['vehicle_id'] as int,
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
        liters: (m['liters'] as num).toDouble(),
        pricePerLiter: (m['price_per_liter'] as num).toDouble(),
        totalCost: (m['total_cost'] as num).toDouble(),
        odometer: (m['odometer'] as num).toDouble(),
        station: (m['station'] as String?) ?? '',
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'vehicle_id': vehicleId,
        'date': date.millisecondsSinceEpoch,
        'liters': liters,
        'price_per_liter': pricePerLiter,
        'total_cost': totalCost,
        'odometer': odometer,
        'station': station,
      };
}
