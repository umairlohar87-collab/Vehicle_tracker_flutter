import '../core/constants.dart';
import '../core/format.dart';
import '../models/expense.dart';
import '../models/refueling.dart';
import '../models/vehicle.dart';

class Trip {
  final String vehicleId;
  final DateTime from;
  final DateTime to;
  final double startOdometer;
  final double endOdometer;
  double get distance => endOdometer - startOdometer;

  const Trip(this.vehicleId, this.from, this.to, this.startOdometer, this.endOdometer);
}

class MonthlyReport {
  final DateTime month;
  final double fuelTotal;
  final double expenseTotal;
  final double litersTotal;
  final double kmDriven;
  final int fillCount;
  final int expenseCount;
  final List<double> dailySpend; // index 0 = day 1
  final Map<String, double> byCategory;
  final List<Refueling> fills;
  final List<Expense> expenses;

  const MonthlyReport({
    required this.month,
    required this.fuelTotal,
    required this.expenseTotal,
    required this.litersTotal,
    required this.kmDriven,
    required this.fillCount,
    required this.expenseCount,
    required this.dailySpend,
    required this.byCategory,
    required this.fills,
    required this.expenses,
  });

  double get totalCost => fuelTotal + expenseTotal;
  double? get costPerKm => kmDriven > 0 ? totalCost / kmDriven : null;
}

/// Pure aggregation over data already loaded from the backend.
class ReportRepo {
  static bool _inMonth(DateTime d, DateTime month) => d.year == month.year && d.month == month.month;

  static MonthlyReport monthly(DateTime month, List<Refueling> refuelings, List<Expense> expenses) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final daily = List<double>.filled(daysInMonth, 0);
    final fills = refuelings.where((r) => _inMonth(r.date, month)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final exps = expenses.where((e) => _inMonth(e.date, month)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    var fuel = 0.0, litersTotal = 0.0, kmDriven = 0.0, expTotal = 0.0;
    for (final r in fills) {
      fuel += r.totalCost;
      litersTotal += r.liters;
      kmDriven += (r.distanceSincePrevious ?? 0).clamp(0, double.infinity);
      daily[r.date.day - 1] += r.totalCost;
    }
    final byCat = <String, double>{};
    for (final e in exps) {
      expTotal += e.amount;
      daily[e.date.day - 1] += e.amount;
      byCat[e.category] = (byCat[e.category] ?? 0) + e.amount;
    }
    return MonthlyReport(
      month: DateTime(month.year, month.month),
      fuelTotal: fuel,
      expenseTotal: expTotal,
      litersTotal: litersTotal,
      kmDriven: kmDriven,
      fillCount: fills.length,
      expenseCount: exps.length,
      dailySpend: daily,
      byCategory: byCat,
      fills: fills,
      expenses: exps,
    );
  }

  /// Segments between consecutive fill-ups, per vehicle.
  static List<Trip> trips(List<Refueling> refuelings) {
    final byVehicle = <String, List<Refueling>>{};
    for (final r in refuelings) {
      byVehicle.putIfAbsent(r.vehicleId, () => []).add(r);
    }
    final out = <Trip>[];
    for (final list in byVehicle.values) {
      list.sort((a, b) => a.odometer.compareTo(b.odometer));
      for (var i = 1; i < list.length; i++) {
        final d = list[i].odometer - list[i - 1].odometer;
        if (d > 0) {
          out.add(Trip(list[i].vehicleId, list[i - 1].date, list[i].date, list[i - 1].odometer, list[i].odometer));
        }
      }
    }
    return out;
  }

  static List<Expense> topExpenses(List<Expense> e, [int n = 5]) =>
      ([...e]..sort((a, b) => b.amount.compareTo(a.amount))).take(n).toList();

  static List<Refueling> topFills(List<Refueling> r, [int n = 5]) =>
      ([...r]..sort((a, b) => b.totalCost.compareTo(a.totalCost))).take(n).toList();

  static List<Trip> topTrips(List<Refueling> r, [int n = 5]) =>
      (trips(r)..sort((a, b) => b.distance.compareTo(a.distance))).take(n).toList();

  /// Fuel cost per month for the last [months] months, oldest first.
  static List<(DateTime, double)> monthlyFuel(List<Refueling> r, {int months = 6}) {
    final now = DateTime.now();
    return List.generate(months, (i) {
      final m = DateTime(now.year, now.month - (months - 1 - i));
      final total = r.where((x) => _inMonth(x.date, m)).fold(0.0, (s, x) => s + x.totalCost);
      return (m, total);
    });
  }

  static Map<String, double> byCategory(List<Expense> e) {
    final map = <String, double>{};
    for (final x in e) {
      map[x.category] = (map[x.category] ?? 0) + x.amount;
    }
    return Map.fromEntries(map.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
  }

  static String csv(MonthlyReport r, Map<String, Vehicle> vehicles) {
    String esc(String s) => '"${s.replaceAll('"', '""')}"';
    String vName(String id) => vehicles[id]?.name ?? 'Vehicle';
    final b = StringBuffer()
      ..writeln('Vehicle Tracker - Monthly Report,${esc(monthLabel(r.month))}')
      ..writeln()
      ..writeln('Summary')
      ..writeln('Fuel cost ($kCurrency),${r.fuelTotal.toStringAsFixed(2)}')
      ..writeln('Other expenses ($kCurrency),${r.expenseTotal.toStringAsFixed(2)}')
      ..writeln('Total cost ($kCurrency),${r.totalCost.toStringAsFixed(2)}')
      ..writeln('Fuel (L),${r.litersTotal.toStringAsFixed(2)}')
      ..writeln('Distance (km),${r.kmDriven.toStringAsFixed(0)}')
      ..writeln('Cost per km ($kCurrency),${r.costPerKm?.toStringAsFixed(2) ?? '-'}')
      ..writeln()
      ..writeln('Refuelings')
      ..writeln('Date,Vehicle,Liters,Price/L,Total,Odometer,Station');
    for (final f in r.fills) {
      b.writeln([
        dateLabel(f.date),
        esc(vName(f.vehicleId)),
        f.liters.toStringAsFixed(2),
        f.pricePerLiter.toStringAsFixed(2),
        f.totalCost.toStringAsFixed(2),
        f.odometer.toStringAsFixed(0),
        esc(f.station),
      ].join(','));
    }
    b
      ..writeln()
      ..writeln('Expenses')
      ..writeln('Date,Vehicle,Category,Amount,Note');
    for (final e in r.expenses) {
      b.writeln([
        dateLabel(e.date),
        esc(vName(e.vehicleId)),
        e.category,
        e.amount.toStringAsFixed(2),
        esc(e.note),
      ].join(','));
    }
    return b.toString();
  }
}
