import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'services/api_client.dart';
import 'services/push_service.dart';
import 'services/secure_storage_service.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = SecureStorageService();
  final apiClient = ApiClient();
  final pushService = PushService(apiClient: apiClient);
  final authProvider = AuthProvider(
    apiClient: apiClient,
    storage: storage,
    pushService: pushService,
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<SecureStorageService>.value(value: storage),
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider<PushService>.value(value: pushService),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ],
      child: VehicleTrackerApp(
        authProvider: authProvider,
        pushService: pushService,
      ),
    ),
  );
}

class VehicleTrackerApp extends StatefulWidget {
  final AuthProvider authProvider;
  final PushService? pushService;

  const VehicleTrackerApp({
    super.key,
    required this.authProvider,
    this.pushService,
  });

  @override
  State<VehicleTrackerApp> createState() => _VehicleTrackerAppState();
}

class _VehicleTrackerAppState extends State<VehicleTrackerApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildAppRouter(
      widget.authProvider,
      navigatorKey: rootNavigatorKey,
    );
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await widget.pushService?.initialize(
      getRouter: () => _router,
      navigatorKey: rootNavigatorKey,
    );
    if (widget.authProvider.status == AuthStatus.loading) {
      await widget.authProvider.init();
    }
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Vehicle Tracker',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
