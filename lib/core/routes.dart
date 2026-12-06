/// Named routes for GoRouter, enabling deep-linking (e.g. notification taps -> notifications).
class AppRoutes {
  AppRoutes._();

  static const String splash = 'splash';
  static const String login = 'login';
  static const String register = 'register';
  static const String otp = 'otp';
  static const String home = 'home';

  // Detail routes
  static const String vehicleDetail = 'vehicle-detail';
  static const String tripDetail = 'trip-detail';

  // 12 Drawer routes
  static const String addRefueling = 'add-refueling';
  static const String refuelingLog = 'refueling-log';
  static const String refuelingSummary = 'refueling-summary';
  static const String topHistory = 'top-history';
  static const String addExpense = 'add-expense';
  static const String expenseLog = 'expense-log';
  static const String expenseSummary = 'expense-summary';
  static const String monthlyReport = 'monthly-report';
  static const String sharedVehicles = 'shared-vehicles';
  static const String pendingInvitations = 'pending-invitations';
  static const String notifications = 'notifications';
  static const String subscription = 'subscription';
}
