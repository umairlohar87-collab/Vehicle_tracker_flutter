import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'auth_provider.dart';
import 'expense_provider.dart';
import 'notification_provider.dart';
import 'reminder_provider.dart';
import 'refueling_provider.dart';
import 'vehicle_provider.dart';

/// Reloads every data provider for the signed-in user from the backend.
/// Network failures switch the app to the Service unavailable screen (see
/// ApiClient.onUnreachable), so errors are swallowed here.
Future<void> refreshAll(BuildContext context) async {
  final user = context.read<AuthProvider>().user;
  if (user == null) return;
  final vehicles = context.read<VehicleProvider>();
  final refuelings = context.read<RefuelingProvider>();
  final expenses = context.read<ExpenseProvider>();
  final reminders = context.read<ReminderProvider>();
  final notifications = context.read<NotificationProvider>();

  try {
    await vehicles.load();
    await Future.wait([
      refuelings.load(),
      expenses.load(),
      reminders.load(vehicles.byId),
      notifications.load(),
    ]);
  } catch (e) {
    debugPrint('refreshAll failed: $e');
  }
}

void clearAll(BuildContext context) {
  context.read<VehicleProvider>().clear();
  context.read<RefuelingProvider>().clear();
  context.read<ExpenseProvider>().clear();
  context.read<ReminderProvider>().clear();
  context.read<NotificationProvider>().clear();
}
