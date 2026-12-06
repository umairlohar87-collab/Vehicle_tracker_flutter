import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/otp_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/drawer/monthly_report_screen.dart';
import '../screens/drawer/notifications_screen.dart';
import '../screens/drawer/pending_invitations_screen.dart';
import '../screens/drawer/placeholder_drawer_screens.dart';
import '../screens/drawer/shared_vehicles_screen.dart';
import '../screens/drawer/top_history_screen.dart';
import '../screens/home/home_shell.dart';
import '../screens/trips/trip_detail_screen.dart';
import '../screens/vehicles/vehicle_detail_screen.dart';
import 'routes.dart';

/// Builds the application's [GoRouter] with named routes so push notification
/// taps can deep-link directly to `/notifications` or `/vehicle/:id`.
GoRouter buildAppRouter(
  AuthProvider authProvider, {
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/splash',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final status = authProvider.status;
      final loc = state.matchedLocation;

      if (status == AuthStatus.loading) {
        return loc == '/splash' ? null : '/splash';
      }
      if (status == AuthStatus.awaitingOtp) {
        return loc == '/otp' ? null : '/otp';
      }
      if (status == AuthStatus.signedOut) {
        if (loc == '/login' || loc == '/register' || loc == '/otp') return null;
        return '/login';
      }
      if (loc == '/splash' ||
          loc == '/login' ||
          loc == '/register' ||
          loc == '/otp') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        name: AppRoutes.splash,
        path: '/splash',
        builder: (context, state) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        name: AppRoutes.login,
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        name: AppRoutes.register,
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        name: AppRoutes.otp,
        path: '/otp',
        builder: (context, state) => const OtpScreen(),
      ),
      GoRoute(
        name: AppRoutes.home,
        path: '/home',
        builder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return HomeShell(initialTabIndex: tab);
        },
      ),
      GoRoute(
        name: AppRoutes.vehicleDetail,
        path: '/vehicle/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return VehicleDetailScreen(vehicleId: id);
        },
      ),
      GoRoute(
        name: AppRoutes.tripDetail,
        path: '/trip/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return TripDetailScreen(tripId: id);
        },
      ),
      GoRoute(
        name: AppRoutes.addRefueling,
        path: '/refueling/add',
        builder: (context, state) => const AddRefuelingScreen(),
      ),
      GoRoute(
        name: AppRoutes.refuelingLog,
        path: '/refueling/log',
        builder: (context, state) => const RefuelingLogScreen(),
      ),
      GoRoute(
        name: AppRoutes.refuelingSummary,
        path: '/refueling/summary',
        builder: (context, state) => const RefuelingSummaryScreen(),
      ),
      GoRoute(
        name: AppRoutes.topHistory,
        path: '/history',
        builder: (context, state) => const TopHistoryScreen(),
      ),
      GoRoute(
        name: AppRoutes.addExpense,
        path: '/expenses/add',
        builder: (context, state) => const AddExpenseScreen(),
      ),
      GoRoute(
        name: AppRoutes.expenseLog,
        path: '/expenses/log',
        builder: (context, state) => const ExpenseLogScreen(),
      ),
      GoRoute(
        name: AppRoutes.expenseSummary,
        path: '/expenses/summary',
        builder: (context, state) => const ExpenseSummaryScreen(),
      ),
      GoRoute(
        name: AppRoutes.monthlyReport,
        path: '/reports/monthly',
        builder: (context, state) => const MonthlyReportScreen(),
      ),
      GoRoute(
        name: AppRoutes.sharedVehicles,
        path: '/shared-vehicles',
        builder: (context, state) => const SharedVehiclesScreen(),
      ),
      GoRoute(
        name: AppRoutes.pendingInvitations,
        path: '/invitations',
        builder: (context, state) => const PendingInvitationsScreen(),
      ),
      GoRoute(
        name: AppRoutes.notifications,
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        name: AppRoutes.subscription,
        path: '/subscription',
        builder: (context, state) => const SubscriptionScreen(),
      ),
    ],
  );
}
