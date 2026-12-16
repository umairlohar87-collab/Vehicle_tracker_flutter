// With the backend down, the app shows only the Service unavailable screen:
// no login, no home shell, and the system back gesture cannot leave it.
//
//   flutter test test/service_unavailable_gate_test.dart --dart-define=API_BASE_URL=http://127.0.0.1:18080
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vehicle_tracker_flutter/app.dart';
import 'package:vehicle_tracker_flutter/config.dart';
import 'package:vehicle_tracker_flutter/providers/auth_provider.dart';
import 'package:vehicle_tracker_flutter/screens/auth/login_screen.dart';
import 'package:vehicle_tracker_flutter/screens/gate/service_unavailable_screen.dart';
import 'package:vehicle_tracker_flutter/screens/home/home_shell.dart';

void main() {
  testWidgets('backend down: only ServiceUnavailableScreen is reachable', (tester) async {
    // Nothing listens on the configured URL, so /api/health fails.
    final auth = AuthProvider();
    await tester.runAsync(auth.bootstrap);
    expect(auth.status, AuthStatus.serviceUnavailable);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: auth, child: const VehicleTrackerApp()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ServiceUnavailableScreen), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(HomeShell), findsNothing);

    // System back must not pop the gate.
    final popped = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(popped, isTrue, reason: 'PopScope should swallow the back gesture');
    expect(find.byType(ServiceUnavailableScreen), findsOneWidget);
  }, skip: !isApiConfigured);
}
