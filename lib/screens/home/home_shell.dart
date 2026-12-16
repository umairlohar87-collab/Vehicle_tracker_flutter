import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../providers/notification_provider.dart';
import '../../providers/refresh.dart';
import '../../services/notification_service.dart';
import '../../services/prefs_service.dart';
import '../../services/push_service.dart';
import '../../widgets/app_drawer.dart';
import '../notifications_screen.dart';
import '../reminders/reminder_form_screen.dart';
import '../tabs/analysis_tab.dart';
import '../tabs/dashboard_tab.dart';
import '../tabs/profile_tab.dart';
import '../tabs/reminder_tab.dart';
import '../tabs/vehicles_tab.dart';
import '../vehicles/vehicle_form_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['Dashboard', 'Vehicles', 'Reminders', 'Analysis', 'Profile'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await refreshAll(context);
      if (PrefsService.notificationsEnabled) {
        await NotificationService.requestPermission();
      }
      final opened = PushService.pendingOpen;
      PushService.pendingOpen = null;
      if (opened != null && mounted) _openNotifications(opened);
    });
    PushService.onForegroundMessage = _onForegroundPush;
    PushService.onOpened = _openNotifications;
  }

  @override
  void dispose() {
    PushService.onForegroundMessage = null;
    PushService.onOpened = null;
    super.dispose();
  }

  /// Foreground push: add it to the list and show it in-app.
  Future<void> _onForegroundPush(RemoteMessage m) async {
    if (!mounted) return;
    await context.read<NotificationProvider>().reload().catchError((_) {});
    final ctx = rootNavigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    final n = m.notification;
    showDialog<void>(
      context: ctx,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.notifications_active_outlined, color: AppColors.danger),
        title: Text(n?.title ?? 'Vehicle alert'),
        content: Text(n?.body ?? ''),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Dismiss')),
          FilledButton(
            onPressed: () {
              Navigator.pop(c);
              _openNotifications(m);
            },
            child: const Text('View'),
          ),
        ],
      ),
    );
  }

  /// Notification tapped (background / terminated): open the Notification screen.
  Future<void> _openNotifications(RemoteMessage _) async {
    if (!mounted) return;
    await context.read<NotificationProvider>().reload().catchError((_) {});
    final nav = rootNavigatorKey.currentState;
    nav?.popUntil((r) => r.isFirst);
    nav?.push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
  }

  void _goTo(int i) => setState(() => _index = i);

  Widget? _fab() {
    switch (_index) {
      case 1:
        return FloatingActionButton.extended(
          onPressed: () => push(context, const VehicleFormScreen()),
          icon: const Icon(Icons.add),
          label: const Text('Add vehicle'),
        );
      case 2:
        return FloatingActionButton.extended(
          onPressed: () => push(context, const ReminderFormScreen()),
          icon: const Icon(Icons.add_alert_outlined),
          label: const Text('Add reminder'),
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationProvider>().unreadCount;
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => push(context, const NotificationsScreen()),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              backgroundColor: AppColors.danger,
              child: const Icon(Icons.notifications_none),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: AppDrawer(onDashboard: () => _goTo(0)),
      floatingActionButton: _fab(),
      body: IndexedStack(
        index: _index,
        children: [
          DashboardTab(onNavigateTab: _goTo),
          const VehiclesTab(),
          const ReminderTab(),
          const AnalysisTab(),
          const ProfileTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.directions_car_outlined), selectedIcon: Icon(Icons.directions_car), label: 'Vehicle'),
          NavigationDestination(icon: Icon(Icons.alarm_outlined), selectedIcon: Icon(Icons.alarm), label: 'Reminder'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Analysis'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
