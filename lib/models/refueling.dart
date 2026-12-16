import '_json.dart';

class Refueling {
  final String? id;
  final String vehicleId;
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

  factory Refueling.fromJson(Map<String, dynamic> m) => Refueling(
        id: m['id'] as String,
        vehicleId: m['vehicleId'] as String,
        date: parseDate(m['date']),
        liters: toDouble(m['liters']),
        pricePerLiter: toDouble(m['pricePerLiter']),
        totalCost: toDouble(m['totalCost']),
        odometer: toDouble(m['odometer']),
        station: (m['station'] as String?) ?? '',
      );

  Map<String, Object?> toJson() => {
        'vehicleId': vehicleId,
        'date': isoUtc(date),
        'liters': liters,
        'pricePerLiter': pricePerLiter,
        'totalCost': totalCost,
        'odometer': odometer,
        'station': station,
      };
}
