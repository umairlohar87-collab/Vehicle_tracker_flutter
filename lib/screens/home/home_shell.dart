import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../providers/notification_provider.dart';
import '../../providers/refresh.dart';
import '../../services/notification_service.dart';
import '../../services/prefs_service.dart';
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
    });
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
