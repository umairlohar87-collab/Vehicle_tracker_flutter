import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../services/password_hasher.dart';

/// Inserts the first-launch demo data. Runs once, inside onCreate.
class Seeder {
  static Future<void> seed(Database db) async {
    final now = DateTime.now();
    int ms(DateTime d) => d.millisecondsSinceEpoch;
    DateTime daysAgo(int d, [int hour = 10]) =>
        DateTime(now.year, now.month, now.day, hour).subtract(Duration(days: d));
    DateTime daysAhead(int d) => DateTime(now.year, now.month, now.day).add(Duration(days: d));

    await db.transaction((txn) async {
      // --- user ----------------------------------------------------------
      final salt = PasswordHasher.newSalt();
      final userId = await txn.insert('users', {
        'name': 'Umair Khan',
        'email': kDemoEmail,
        'phone': '+92 300 1234567',
        'password_hash': PasswordHasher.hash(kDemoPassword, salt),
        'salt': salt,
        'created_at': ms(daysAgo(120)),
      });
      await txn.insert('subscriptions', {
        'user_id': userId,
        'plan': 'free',
        'status': 'active',
        'started_at': ms(daysAgo(120)),
      });

      // --- 2 vehicles ----------------------------------------------------
      final civic = await txn.insert('vehicles', {
        'user_id': userId,
        'make': 'Honda',
        'model': 'Civic',
        'year': 2021,
        'plate': 'LEA-2147',
        'fuel_type': 'Petrol',
        'odometer': 42850.0,
        'theft_alert_enabled': 1,
        'created_at': ms(daysAgo(118)),
      });
      final corolla = await txn.insert('vehicles', {
        'user_id': userId,
        'make': 'Toyota',
        'model': 'Corolla',
        'year': 2019,
        'plate': 'KHI-8830',
        'fuel_type': 'Petrol',
        'odometer': 68420.0,
        'theft_alert_enabled': 0,
        'created_at': ms(daysAgo(110)),
      });

      // --- 6 refuelings --------------------------------------------------
      final fills = [
        (civic, 75, 38.0, 272.5, 41210.0, 'PSO Gulberg'),
        (civic, 48, 35.5, 268.9, 41820.0, 'Shell Main Blvd'),
        (civic, 20, 40.2, 276.4, 42480.0, 'Total Parco DHA'),
        (corolla, 70, 42.0, 270.0, 67100.0, 'PSO Clifton'),
        (corolla, 40, 39.0, 268.9, 67760.0, 'Attock Shahrah-e-Faisal'),
        (corolla, 9, 41.5, 276.4, 68420.0, 'Shell Tariq Road'),
      ];
      for (final f in fills) {
        await txn.insert('refuelings', {
          'vehicle_id': f.$1,
          'date': ms(daysAgo(f.$2, 9)),
          'liters': f.$3,
          'price_per_liter': f.$4,
          'total_cost': double.parse((f.$3 * f.$4).toStringAsFixed(2)),
          'odometer': f.$5,
          'station': f.$6,
        });
      }

      // --- 8 expenses ----------------------------------------------------
      final expenses = [
        (civic, 80, 'service', 14500.0, 'Periodic maintenance at 40k km'),
        (civic, 60, 'insurance', 38000.0, 'Annual comprehensive insurance'),
        (civic, 33, 'toll', 650.0, 'Motorway M-2 toll'),
        (civic, 12, 'parking', 300.0, 'Mall parking'),
        (corolla, 66, 'repair', 9200.0, 'Brake pads replaced'),
        (corolla, 41, 'fuel', 2500.0, 'Jerry can top-up'),
        (corolla, 18, 'other', 1800.0, 'Car wash & detailing'),
        (corolla, 5, 'toll', 420.0, 'Lyari expressway toll'),
      ];
      for (final e in expenses) {
        await txn.insert('expenses', {
          'vehicle_id': e.$1,
          'user_id': userId,
          'date': ms(daysAgo(e.$2, 14)),
          'category': e.$3,
          'amount': e.$4,
          'note': e.$5,
        });
      }

      // --- 4 reminders (1 overdue, 2 upcoming, 1 done) -------------------
      await txn.insert('reminders', {
        'vehicle_id': civic,
        'user_id': userId,
        'title': 'Engine oil change',
        'type': 'Oil Change',
        'due_date': ms(daysAgo(3, 0)),
        'is_done': 0,
        'created_at': ms(daysAgo(40)),
      });
      await txn.insert('reminders', {
        'vehicle_id': corolla,
        'user_id': userId,
        'title': 'Insurance renewal',
        'type': 'Insurance',
        'due_date': ms(daysAhead(12)),
        'is_done': 0,
        'created_at': ms(daysAgo(20)),
      });
      await txn.insert('reminders', {
        'vehicle_id': corolla,
        'user_id': userId,
        'title': '70,000 km major service',
        'type': 'Service',
        'due_odometer': 70000.0,
        'is_done': 0,
        'created_at': ms(daysAgo(15)),
      });
      await txn.insert('reminders', {
        'vehicle_id': civic,
        'user_id': userId,
        'title': 'Tyre rotation',
        'type': 'Tyre Rotation',
        'due_date': ms(daysAgo(25, 0)),
        'is_done': 1,
        'created_at': ms(daysAgo(60)),
      });

      // --- 5 alerts ------------------------------------------------------
      final alerts = [
        (civic, 'IGNITION_ON', 'Honda Civic was started.', Duration(hours: 2)),
        (corolla, 'OVERSPEED', 'Toyota Corolla exceeded 120 km/h.', Duration(hours: 9)),
        (civic, 'THEFT_ALERT', 'Movement detected while Honda Civic was parked.', Duration(days: 1, hours: 3)),
        (corolla, 'LOW_FUEL', 'Toyota Corolla fuel level below 15%.', Duration(days: 3)),
        (civic, 'MAINTENANCE_DUE', 'Honda Civic oil change is due.', Duration(days: 4)),
      ];
      for (final a in alerts) {
        await txn.insert('alerts', {
          'vehicle_id': a.$1,
          'type': a.$2,
          'message': a.$3,
          'created_at': ms(now.subtract(a.$4)),
        });
      }

      // --- 10 notifications (first 4 unread) ----------------------------
      final notes = [
        ('⚠️ Vehicle Started', 'Your Honda Civic was started.', Duration(hours: 2)),
        ('Overspeed detected', 'Toyota Corolla exceeded 120 km/h on Shahrah-e-Faisal.', Duration(hours: 9)),
        ('Theft alert', 'Movement detected while Honda Civic was parked.', Duration(days: 1, hours: 3)),
        ('Reminder overdue', 'Engine oil change for Honda Civic is overdue.', Duration(days: 2)),
        ('Low fuel', 'Toyota Corolla fuel level below 15%.', Duration(days: 3)),
        ('Refueling logged', '41.5 L added to Toyota Corolla at Shell Tariq Road.', Duration(days: 9)),
        ('Expense added', 'Parking — Rs 300 for Honda Civic.', Duration(days: 12)),
        ('Monthly report ready', 'Your monthly vehicle report is available.', Duration(days: 20)),
        ('Reminder completed', 'Tyre rotation for Honda Civic marked as done.', Duration(days: 25)),
        ('Welcome to Vehicle Tracker', 'Track fuel, expenses and reminders — fully offline.', Duration(days: 120)),
      ];
      for (var i = 0; i < notes.length; i++) {
        await txn.insert('notifications', {
          'user_id': userId,
          'title': notes[i].$1,
          'body': notes[i].$2,
          'is_read': i < 4 ? 0 : 1,
          'created_at': ms(now.subtract(notes[i].$3)),
        });
      }
    });
  }
}
