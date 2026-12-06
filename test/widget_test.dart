import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:vehicle_tracker_flutter/main.dart';
import 'package:vehicle_tracker_flutter/providers/auth_provider.dart';
import 'package:vehicle_tracker_flutter/services/api_client.dart';
import 'package:vehicle_tracker_flutter/services/secure_storage_service.dart';

class _MemorySecureStorage extends SecureStorageService {
  String? _token;
  String? _url;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async => _token = token;

  @override
  Future<void> deleteToken() async => _token = null;

  @override
  Future<String?> readServerUrl() async => _url;

  @override
  Future<void> writeServerUrl(String url) async => _url = url;
}

class _FakeSignedInAuthProvider extends AuthProvider {
  _FakeSignedInAuthProvider({
    required super.apiClient,
    required super.storage,
  });

  @override
  AuthStatus get status => AuthStatus.signedIn;
}

class _FakeApiClient extends ApiClient {
  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Duration timeout = const Duration(seconds: 20),
    bool auth = true,
  }) async {
    if (path == '/api/v1/dashboard') {
      return {
        'summary': {
          'vehicles': 2,
          'devices': 2,
          'onlineDevices': 1,
          'openAlerts': 1,
          'activeTrips': 1,
        },
        'recentAlerts': [
          {
            'id': 'a1',
            'kind': 'IGNITION_ON',
            'severity': 'WARNING',
            'message': 'Ignition turned on: ABC-123',
            'ts': DateTime.now().toIso8601String(),
          },
        ],
        'trend': [
          {'day': '2026-12-05', 'km': 42.5, 'trips': 2},
          {'day': '2026-12-06', 'km': 18.0, 'trips': 1},
        ],
      };
    }
    if (path == '/api/v1/vehicles') {
      return {
        'vehicles': [
          {
            'id': 'v1',
            'plate': 'ABC-123',
            'make': 'Toyota',
            'model': 'Hilux',
            'status': 'ACTIVE',
            'odometer': 12500000,
            '_count': {'trips': 3, 'alerts': 1},
          },
        ],
      };
    }
    if (path == '/api/v1/maintenance') {
      return {'records': <dynamic>[]};
    }
    if (path.startsWith('/api/v1/reports')) {
      return {
        'days': 30,
        'totals': {'trips': 3, 'distanceM': 60500, 'durationS': 3600, 'idleTimeS': 300},
        'perVehicle': [
          {
            'vehicleId': 'v1',
            'plate': 'ABC-123',
            'trips': 3,
            'distanceM': 60500,
            'durationS': 3600,
            'idleTimeS': 300,
            'maxSpeed': 95,
          },
        ],
        'perDay': [
          {'day': '2026-12-05', 'distanceM': 42500, 'trips': 2},
          {'day': '2026-12-06', 'distanceM': 18000, 'trips': 1},
        ],
        'alertsByKind': [
          {'kind': 'IGNITION_ON', 'count': 1},
        ],
      };
    }
    if (path.startsWith('/api/v1/alerts')) {
      return {'alerts': <dynamic>[], 'unacknowledged': 0};
    }
    if (path == '/api/v1/alert-rules') {
      return {'rules': <dynamic>[]};
    }
    return <String, dynamic>{};
  }
}

void main() {
  testWidgets('Shows Sign in screen when no token is stored', (WidgetTester tester) async {
    final storage = _MemorySecureStorage();
    final apiClient = _FakeApiClient();
    final authProvider = AuthProvider(apiClient: apiClient, storage: storage);
    await authProvider.init();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<SecureStorageService>.value(value: storage),
          Provider<ApiClient>.value(value: apiClient),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ],
        child: VehicleTrackerApp(authProvider: authProvider),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);
    expect(find.widgetWithText(TextField, 'Email'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Password'), findsOneWidget);
  });

  testWidgets('HomeShell renders live Dashboard, Vehicle, Analysis tabs and 12 drawer items',
      (WidgetTester tester) async {
    final storage = _MemorySecureStorage();
    final apiClient = _FakeApiClient();
    final authProvider = _FakeSignedInAuthProvider(
      apiClient: apiClient,
      storage: storage,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<SecureStorageService>.value(value: storage),
          Provider<ApiClient>.value(value: apiClient),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ],
        child: VehicleTrackerApp(authProvider: authProvider),
      ),
    );
    await tester.pumpAndSettle();

    // Dashboard summary & recent alert from fake API (scroll down to Recent alerts)
    await tester.scrollUntilVisible(
      find.text('Ignition turned on: ABC-123'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ignition turned on: ABC-123'), findsOneWidget);

    // Switch to Vehicle tab
    await tester.tap(find.text('Vehicle').last);
    await tester.pumpAndSettle();
    expect(find.text('ABC-123'), findsWidgets);

    // Switch to Analysis tab
    await tester.tap(find.text('Analysis').last);
    await tester.pumpAndSettle();
    expect(find.text('60.5 km'), findsOneWidget);

    // Open Drawer and verify all 12 items, then navigate to Notification
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    final drawerScrollable = find.descendant(
      of: find.byType(Drawer),
      matching: find.byType(Scrollable),
    );
    for (final label in [
      'Add Refueling',
      'Refueling Log',
      'Refueling Summary',
      'Top History',
      'Add Expense',
      'Expense Log',
      'Expense Summary',
      'Monthly Report',
      'Shared Vehicles',
      'Pending Invitations',
      'Notification',
      'Subscription',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        200,
        scrollable: drawerScrollable,
      );
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Notification'));
    await tester.pumpAndSettle();
    expect(find.text('Notification'), findsWidgets);
  });
}
