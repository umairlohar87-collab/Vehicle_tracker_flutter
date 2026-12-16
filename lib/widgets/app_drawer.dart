import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/nav.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../screens/admin/admin_users_screen.dart';
import '../screens/expenses/add_expense_screen.dart';
import '../screens/expenses/expense_log_screen.dart';
import '../screens/expenses/expense_summary_screen.dart';
import '../screens/geofence/geofence_list_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/refueling/add_refueling_screen.dart';
import '../screens/refueling/refueling_log_screen.dart';
import '../screens/refueling/refueling_summary_screen.dart';
import '../screens/reports/monthly_report_screen.dart';
import '../screens/reports/top_history_screen.dart';
import '../screens/sharing/pending_invitations_screen.dart';
import '../screens/sharing/shared_vehicles_screen.dart';
import '../screens/subscription_screen.dart';

class AppDrawer extends StatelessWidget {
  final VoidCallback onDashboard;
  const AppDrawer({super.key, required this.onDashboard});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final notifications = context.watch<NotificationProvider>();

    void open(Widget page) {
      Navigator.pop(context);
      push(context, page);
    }

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(kRadius)),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.white,
                    child: Text(initialsOf(user?.name ?? ''),
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.name ?? '',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                            overflow: TextOverflow.ellipsis),
                        Text(user?.phone ?? '',
                            style: const TextStyle(color: Colors.white70, fontSize: 12), overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  _Item(Icons.dashboard_outlined, 'Dashboard', () {
                    Navigator.pop(context);
                    onDashboard();
                  }),
                  const _Group('Fuel'),
                  _Item(Icons.local_gas_station_outlined, 'Add Refueling', () => open(const AddRefuelingScreen())),
                  _Item(Icons.list_alt_outlined, 'Refueling Log', () => open(const RefuelingLogScreen())),
                  _Item(Icons.show_chart, 'Refueling Summary', () => open(const RefuelingSummaryScreen())),
                  _Item(Icons.emoji_events_outlined, 'Top History', () => open(const TopHistoryScreen())),
                  const _Group('Expenses'),
                  _Item(Icons.add_card_outlined, 'Add Expense', () => open(const AddExpenseScreen())),
                  _Item(Icons.receipt_long_outlined, 'Expense Log', () => open(const ExpenseLogScreen())),
                  _Item(Icons.pie_chart_outline, 'Expense Summary', () => open(const ExpenseSummaryScreen())),
                  _Item(Icons.calendar_month_outlined, 'Monthly Report', () => open(const MonthlyReportScreen())),
                  const _Group('Tracking'),
                  _Item(Icons.radar, 'Geofence', () => open(const GeofenceListScreen())),
                  const _Group('Sharing'),
                  _Item(Icons.people_outline, 'Shared Vehicles', () => open(const SharedVehiclesScreen())),
                  _Item(Icons.mail_outline, 'Pending Invitations', () => open(const PendingInvitationsScreen()),
                      count: notifications.pendingInvites),
                  const _Group('Account'),
                  _Item(Icons.notifications_none, 'Notification', () => open(const NotificationsScreen()),
                      count: notifications.unreadCount),
                  _Item(Icons.workspace_premium_outlined, 'Subscription Status', () => open(const SubscriptionScreen())),
                  if (user?.isAdmin ?? false) ...[
                    const _Group('Admin'),
                    _Item(Icons.how_to_reg_outlined, 'User Approvals', () => open(const AdminUsersScreen())),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final String label;
  const _Group(this.label);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(label.toUpperCase(),
            style: const TextStyle(fontSize: 11, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
      );
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int count;
  const _Item(this.icon, this.label, this.onTap, {this.count = 0});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius)),
      leading: Icon(icon, color: AppColors.text),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
      trailing: count > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
              child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            )
          : null,
      onTap: onTap,
    );
  }
}
