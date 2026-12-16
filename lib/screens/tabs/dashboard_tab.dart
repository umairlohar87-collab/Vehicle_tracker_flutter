import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/alert.dart';
import '../../models/reminder.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/refresh.dart';
import '../../providers/refueling_provider.dart';
import '../../providers/reminder_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../widgets/common_widgets.dart';
import '../expenses/add_expense_screen.dart';
import '../map_screen.dart';
import '../refueling/add_refueling_screen.dart';
import '../reminders/reminder_form_screen.dart';
import '../reports/monthly_report_screen.dart';

class DashboardTab extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;
  const DashboardTab({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final vehicles = context.watch<VehicleProvider>().vehicles;
    final refuelings = context.watch<RefuelingProvider>().items;
    final expenses = context.watch<ExpenseProvider>().items;
    final reminders = context.watch<ReminderProvider>();
    final alerts = context.watch<NotificationProvider>().alerts.take(5).toList();

    final now = DateTime.now();
    bool thisMonth(DateTime d) => d.year == now.year && d.month == now.month;
    final fuelMonth = refuelings.where((r) => thisMonth(r.date)).fold(0.0, (s, r) => s + r.totalCost);
    final expMonth = expenses.where((e) => thisMonth(e.date)).fold(0.0, (s, e) => s + e.amount);
    final overdue = reminders.withStatus(ReminderStatus.overdue).length;
    final upcoming = reminders.withStatus(ReminderStatus.upcoming).length;
    final totalKm = vehicles.fold(0.0, (s, v) => s + v.odometer);

    return RefreshIndicator(
      onRefresh: () => refreshAll(context),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          PageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${greeting()},', style: const TextStyle(color: AppColors.textSecondary, fontSize: 15)),
                Text(user?.name.split(' ').first ?? '', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                StatGrid(children: [
                  StatCard(
                    label: 'Vehicles',
                    value: '${vehicles.length}',
                    icon: Icons.directions_car_outlined,
                    onTap: () => onNavigateTab(1),
                  ),
                  StatCard(
                    label: 'Fuel this month',
                    value: money(fuelMonth),
                    icon: Icons.local_gas_station_outlined,
                    color: AppColors.warning,
                  ),
                  StatCard(
                    label: 'Expenses this month',
                    value: money(expMonth),
                    icon: Icons.receipt_long_outlined,
                    color: AppColors.success,
                  ),
                  StatCard(
                    label: overdue > 0 ? '$overdue overdue reminder${overdue == 1 ? '' : 's'}' : 'Upcoming reminders',
                    value: overdue > 0 ? '$overdue' : '$upcoming',
                    icon: Icons.alarm_outlined,
                    color: overdue > 0 ? AppColors.danger : AppColors.primary,
                    onTap: () => onNavigateTab(2),
                  ),
                ]),
                const SizedBox(height: 12),
                AppCard(
                  child: Row(
                    children: [
                      const IconBubble(Icons.speed),
                      const SizedBox(width: 12),
                      const Expanded(child: Text('Total fleet odometer', style: TextStyle(color: AppColors.textSecondary))),
                      Text(km(totalKm), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const SectionHeader('Quick actions'),
                StatGrid(children: [
                  _QuickAction(Icons.local_gas_station, 'Add Refueling', () => push(context, const AddRefuelingScreen())),
                  _QuickAction(Icons.add_card, 'Add Expense', () => push(context, const AddExpenseScreen())),
                  _QuickAction(Icons.add_alert, 'Add Reminder', () => push(context, const ReminderFormScreen())),
                  _QuickAction(Icons.calendar_month, 'Monthly Report', () => push(context, const MonthlyReportScreen())),
                  _QuickAction(Icons.map_outlined, 'Vehicle Map', () => push(context, const MapScreen())),
                ]),
                const SizedBox(height: 12),
                const SectionHeader('Recent alerts'),
                if (alerts.isEmpty)
                  const AppCard(child: Text('No alerts yet.', style: TextStyle(color: AppColors.textSecondary)))
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < alerts.length; i++) ...[
                          if (i > 0) const Divider(height: 1, indent: 68),
                          AlertTile(alert: alerts[i]),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        children: [
          IconBubble(icon, size: 36),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
        ],
      ),
    );
  }
}

Color alertColor(String type) => switch (type) {
      'IGNITION_ON' => AppColors.primary,
      'THEFT_ALERT' => AppColors.danger,
      'OVERSPEED' => AppColors.danger,
      'LOW_FUEL' => AppColors.warning,
      'UNAUTHORIZED_START_ATTEMPT' || 'SPEEDING' || 'SOS' || 'POWER_CUT' => AppColors.danger,
      'GEOFENCE_EXIT' => AppColors.danger,
      'GEOFENCE_ENTER' || 'IMMOBILIZER_DISENGAGED' => AppColors.success,
      _ => AppColors.warning,
    };

class AlertTile extends StatelessWidget {
  final VehicleAlert alert;
  const AlertTile({super.key, required this.alert});

  @override
  Widget build(BuildContext context) {
    final color = alertColor(alert.type);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: IconBubble(kAlertIcons[alert.type] ?? Icons.warning_amber, color: color),
      title: Text(kAlertLabels[alert.type] ?? alert.type, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(alert.message, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Text(relativeTime(alert.createdAt), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
    );
  }
}
