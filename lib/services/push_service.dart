import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/routes.dart';
import 'api_client.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Ignore when Firebase native config (google-services.json) is not present yet.
  }
}

enum PushRegistrationStatus {
  idle,
  unconfigured,
  denied,
  registered,
  error,
}

/// Manages Firebase initialization, FCM token upload (`/api/users/push-token`),
/// foreground alert dialogs, and notification-tap deep-linking.
class PushService extends ChangeNotifier {
  final ApiClient apiClient;

  PushRegistrationStatus _status = PushRegistrationStatus.idle;
  String _statusReason = 'Not registered yet.';
  String? _fcmToken;
  bool _firebaseReady = false;
  bool _listenersAttached = false;

  PushService({required this.apiClient});

  PushRegistrationStatus get status => _status;
  String get statusReason => _statusReason;
  String? get fcmToken => _fcmToken;
  bool get isFirebaseReady => _firebaseReady;

  Future<void> initialize({
    required GoRouter Function() getRouter,
    required GlobalKey<NavigatorState> navigatorKey,
  }) async {
    try {
      if (Firebase.apps.isEmpty) {
        // Uses google-services.json on Android (or firebase_options.dart once generated).
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
    } catch (e) {
      _firebaseReady = false;
      _status = PushRegistrationStatus.unconfigured;
      _statusReason =
          'Firebase not configured yet (add google-services.json / run flutterfire configure): $e';
      notifyListeners();
      return;
    }

    if (_listenersAttached) return;
    _listenersAttached = true;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Foreground alert dialog when a push notification arrives (e.g. C32 ignition ON).
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final ctx = navigatorKey.currentContext;
      if (ctx == null || !ctx.mounted) return;

      final title = message.notification?.title ?? 'Vehicle Alert';
      final body = message.notification?.body ??
          (message.data['message'] as String?) ??
          'New alert received from vehicle tracker.';

      showDialog<void>(
        context: ctx,
        builder: (dialogCtx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded),
              const SizedBox(width: 8),
              Expanded(child: Text(title)),
            ],
          ),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Dismiss'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogCtx).pop();
                getRouter().pushNamed(AppRoutes.notifications);
              },
              child: const Text('View alerts'),
            ),
          ],
        ),
      );
    });

    // Background tap -> deep-link to Notification screen.
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      getRouter().pushNamed(AppRoutes.notifications);
    });

    // Cold-start tap -> deep-link to Notification screen.
    try {
      final initialMessage =
          await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          getRouter().pushNamed(AppRoutes.notifications);
        });
      }
    } catch (_) {}

    FirebaseMessaging.instance.onRegistered.listen((newToken) async {
      _fcmToken = newToken;
      if (apiClient.token != null && apiClient.token!.isNotEmpty) {
        await _postPushToken(newToken);
      }
    });
  }

  /// Requests permission, obtains FCM token via [register] / [onRegistered],
  /// and POSTs it to `/api/users/push-token`.
  Future<void> registerToken() async {
    if (!_firebaseReady) {
      _status = PushRegistrationStatus.unconfigured;
      notifyListeners();
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        _status = PushRegistrationStatus.denied;
        _statusReason = 'Notification permission denied on this device.';
        notifyListeners();
        return;
      }

      final nextTokenFuture = messaging.onRegistered.first.timeout(
        const Duration(seconds: 15),
      );
      await messaging.register();
      final token = _fcmToken ?? await nextTokenFuture;
      if (token.isEmpty) {
        _status = PushRegistrationStatus.error;
        _statusReason = 'FCM returned an empty push token.';
        notifyListeners();
        return;
      }

      _fcmToken = token;
      await _postPushToken(token);
    } catch (e) {
      _status = PushRegistrationStatus.error;
      _statusReason = e.toString();
      notifyListeners();
    }
  }

  Future<void> _postPushToken(String token) async {
    try {
      await apiClient.post(
        '/api/users/push-token',
        body: {'pushToken': token},
      );
      _status = PushRegistrationStatus.registered;
      _statusReason = 'Push alerts active for this device.';
    } on ApiException catch (e) {
      _status = PushRegistrationStatus.error;
      _statusReason = e.message;
    } catch (e) {
      _status = PushRegistrationStatus.error;
      _statusReason = e.toString();
    }
    notifyListeners();
  }

  Future<void> unregisterToken() async {
    if (_fcmToken == null) return;
    try {
      await apiClient.post(
        '/api/users/push-token',
        body: {'pushToken': null},
      );
    } catch (_) {
      // Logout must still succeed if the backend is unreachable.
    }
    _fcmToken = null;
    _status = PushRegistrationStatus.idle;
    _statusReason = 'Signed out.';
    notifyListeners();
  }
}
