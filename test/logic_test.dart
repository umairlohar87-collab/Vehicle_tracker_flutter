import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_tracker_flutter/models/expense.dart';
import 'package:vehicle_tracker_flutter/models/refueling.dart';
import 'package:vehicle_tracker_flutter/models/reminder.dart';
import 'package:vehicle_tracker_flutter/repositories/report_repo.dart';
import 'package:vehicle_tracker_flutter/core/phone.dart';

Refueling fill(String vehicle, DateTime d, double odo, double l, double price, [double? dist]) => Refueling(
      vehicleId: vehicle,
      date: d,
      liters: l,
      pricePerLiter: price,
      totalCost: l * price,
      odometer: odo,
      station: 'S',
      distanceSincePrevious: dist,
    );

void main() {
  test('pakistan phone numbers normalise to E.164', () {
    expect(normalizePkPhone('3001234567'), '+923001234567');
    expect(normalizePkPhone('03001234567'), '+923001234567');
    expect(normalizePkPhone('+92 300-1234567'), '+923001234567');
    expect(normalizePkPhone('923001234567'), '+923001234567');
    expect(normalizePkPhone('2001234567'), isNull); // not a mobile prefix
    expect(normalizePkPhone('300123456'), isNull); // too short
    expect(validatePkPhoneDigits('3001234567'), isNull);
    expect(validatePkPhoneDigits('12'), isNotNull);
  });

  test('monthly report totals, km and cost/km', () {
    final m = DateTime(2026, 3);
    final fills = [
      fill("v1", DateTime(2026, 3, 2), 1000, 40, 100),
      fill("v1", DateTime(2026, 3, 20), 1500, 30, 100, 500),
      fill("v1", DateTime(2026, 4, 1), 1900, 25, 100, 400),
    ];
    final exps = [
      Expense(vehicleId: "v1", userId: "u1", date: DateTime(2026, 3, 5), category: 'toll', amount: 500, note: ''),
    ];
    final r = ReportRepo.monthly(m, fills, exps);
    expect(r.fuelTotal, 7000);
    expect(r.expenseTotal, 500);
    expect(r.kmDriven, 500);
    expect(r.costPerKm, 15);
    expect(r.dailySpend.length, 31);
    expect(r.dailySpend[1], 4000);
    expect(r.dailySpend[4], 500);
  });

  test('top trips are odometer deltas between fill-ups', () {
    final fills = [
      fill("v1", DateTime(2026, 1, 1), 100, 10, 1),
      fill("v1", DateTime(2026, 1, 5), 700, 10, 1),
      fill("v1", DateTime(2026, 1, 9), 900, 10, 1),
      fill("v2", DateTime(2026, 1, 2), 50, 10, 1),
      fill("v2", DateTime(2026, 1, 8), 450, 10, 1),
    ];
    final trips = ReportRepo.topTrips(fills);
    expect(trips.map((t) => t.distance).toList(), [600, 400, 200]);
  });

  test('reminder status: overdue by date and by odometer', () {
    final past = Reminder(vehicleId: "v1", userId: "u1", title: 'a', type: 'Service', dueDate: DateTime.now().subtract(const Duration(days: 2)), createdAt: DateTime.now());
    final future = Reminder(vehicleId: "v1", userId: "u1", title: 'b', type: 'Service', dueDate: DateTime.now().add(const Duration(days: 2)), createdAt: DateTime.now());
    final odo = Reminder(vehicleId: "v1", userId: "u1", title: 'c', type: 'Service', dueOdometer: 5000, createdAt: DateTime.now());
    expect(past.statusFor(0), ReminderStatus.overdue);
    expect(future.statusFor(0), ReminderStatus.upcoming);
    expect(odo.statusFor(4999), ReminderStatus.upcoming);
    expect(odo.statusFor(5000), ReminderStatus.overdue);
  });
}
