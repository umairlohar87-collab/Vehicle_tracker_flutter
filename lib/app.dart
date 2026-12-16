import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/nav.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/biometric_gate_screen.dart';
import 'screens/gate/pending_approval_screen.dart';
import 'screens/gate/rejected_screen.dart';
import 'screens/gate/service_unavailable_screen.dart';
import 'screens/home/home_shell.dart';
import 'screens/splash_screen.dart';

class VehicleTrackerApp extends StatelessWidget {
  const VehicleTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vehicle Tracker',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      navigatorKey: rootNavigatorKey,
      home: const _Root(),
    );
  }
}

/// Picks the top-level screen from the gate/auth state. Each state gets its
/// own key so the navigator stack is reset on login/logout.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final Widget child = switch (auth.status) {
      AuthStatus.unknown => const SplashScreen(),
      AuthStatus.serviceUnavailable => const ServiceUnavailableScreen(),
      AuthStatus.signedOut => const LoginScreen(),
      AuthStatus.pendingApproval => const PendingApprovalScreen(),
      AuthStatus.rejected => const RejectedScreen(),
      AuthStatus.locked => const BiometricGateScreen(),
      AuthStatus.signedIn => HomeShell(key: ValueKey('home-${auth.user?.id}')),
    };
    return AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: child);
  }
}

/// Shown when the APK was built without --dart-define=API_BASE_URL.
class MisconfiguredApp extends StatelessWidget {
  const MisconfiguredApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'This build has no backend URL.\nRebuild with --dart-define=API_BASE_URL=https://…',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
