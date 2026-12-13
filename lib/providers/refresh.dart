import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'auth_provider.dart';
import 'expense_provider.dart';
import 'notification_provider.dart';
import 'reminder_provider.dart';
import 'refueling_provider.dart';
import 'vehicle_provider.dart';

/// Reloads every data provider for the signed-in user from SQLite.
Future<void> refreshAll(BuildContext context) async {
  final user = context.read<AuthProvider>().user;
  if (user == null) return;
  final vehicles = context.read<VehicleProvider>();
  final refuelings = context.read<RefuelingProvider>();
  final expenses = context.read<ExpenseProvider>();
  final reminders = context.read<ReminderProvider>();
  final notifications = context.read<NotificationProvider>();

  await vehicles.load(user);
  final ids = vehicles.ids;
  await Future.wait([
    refuelings.load(ids),
    expenses.load(ids),
    reminders.load(ids, vehicles.byId),
    notifications.load(user, ids),
  ]);
}

void clearAll(BuildContext context) {
  context.read<VehicleProvider>().clear();
  context.read<RefuelingProvider>().clear();
  context.read<ExpenseProvider>().clear();
  context.read<ReminderProvider>().clear();
  context.read<NotificationProvider>().clear();
}
