import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/routes.dart';
import '../providers/auth_provider.dart';

class DrawerNavItem {
  final String title;
  final String routeName;
  final IconData icon;
  final String group;

  const DrawerNavItem({
    required this.title,
    required this.routeName,
    required this.icon,
    required this.group,
  });
}

/// All 12 sidebar items requested for the navigation drawer.
const List<DrawerNavItem> kDrawerItems = [
  DrawerNavItem(
    title: 'Add Refueling',
    routeName: AppRoutes.addRefueling,
    icon: Icons.local_gas_station_outlined,
    group: 'Refueling',
  ),
  DrawerNavItem(
    title: 'Refueling Log',
    routeName: AppRoutes.refuelingLog,
    icon: Icons.receipt_long_outlined,
    group: 'Refueling',
  ),
  DrawerNavItem(
    title: 'Refueling Summary',
    routeName: AppRoutes.refuelingSummary,
    icon: Icons.summarize_outlined,
    group: 'Refueling',
  ),
  DrawerNavItem(
    title: 'Top History',
    routeName: AppRoutes.topHistory,
    icon: Icons.history_outlined,
    group: 'History & Reports',
  ),
  DrawerNavItem(
    title: 'Add Expense',
    routeName: AppRoutes.addExpense,
    icon: Icons.add_card_outlined,
    group: 'Expenses',
  ),
  DrawerNavItem(
    title: 'Expense Log',
    routeName: AppRoutes.expenseLog,
    icon: Icons.list_alt_outlined,
    group: 'Expenses',
  ),
  DrawerNavItem(
    title: 'Expense Summary',
    routeName: AppRoutes.expenseSummary,
    icon: Icons.pie_chart_outline,
    group: 'Expenses',
  ),
  DrawerNavItem(
    title: 'Monthly Report',
    routeName: AppRoutes.monthlyReport,
    icon: Icons.calendar_month_outlined,
    group: 'History & Reports',
  ),
  DrawerNavItem(
    title: 'Shared Vehicles',
    routeName: AppRoutes.sharedVehicles,
    icon: Icons.share_outlined,
    group: 'Fleet & Account',
  ),
  DrawerNavItem(
    title: 'Pending Invitations',
    routeName: AppRoutes.pendingInvitations,
    icon: Icons.mail_outline,
    group: 'Fleet & Account',
  ),
  DrawerNavItem(
    title: 'Notification',
    routeName: AppRoutes.notifications,
    icon: Icons.notifications_outlined,
    group: 'Fleet & Account',
  ),
  DrawerNavItem(
    title: 'Subscription',
    routeName: AppRoutes.subscription,
    icon: Icons.workspace_premium_outlined,
    group: 'Fleet & Account',
  ),
];

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final theme = Theme.of(context);

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: theme.dividerColor),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    child: Text(
                      (user?.displayName.isNotEmpty ?? false)
                          ? user!.displayName[0].toUpperCase()
                          : 'V',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'Vehicle Tracker',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user != null
                              ? '${user.org.name} · ${user.role}'
                              : auth.serverUrl,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: kDrawerItems.length,
                itemBuilder: (context, index) {
                  final item = kDrawerItems[index];
                  return ListTile(
                    leading: Icon(item.icon),
                    title: Text(item.title),
                    dense: true,
                    onTap: () {
                      Navigator.of(context).pop();
                      context.pushNamed(item.routeName);
                    },
                  );
                },
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () async {
                Navigator.of(context).pop();
                await auth.signOut();
              },
            ),
          ],
        ),
      ),
    );
  }
}
