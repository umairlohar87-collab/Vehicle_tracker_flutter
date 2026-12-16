import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';

import '../repositories/auth_repo.dart';
import 'notification_service.dart';
import 'prefs_service.dart';

/// Background isolate entry point. Notification messages are shown by the
/// system on channel "alerts"; nothing else to do here.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {}

/// FCM: token registration with the backend and message routing.
class PushService {
  static final _fcm = FirebaseMessaging.instance;
  static bool _listening = false;
  static bool _refreshListening = false;

  /// Foreground message: the home shell reloads the list and shows a dialog.
  static void Function(RemoteMessage message)? onForegroundMessage;

  /// A notification was tapped: the home shell opens the Notification screen.
  static void Function(RemoteMessage message)? onOpened;

  /// Tap that launched the app from terminated state, consumed by the shell.
  static RemoteMessage? pendingOpen;

  static Future<void> init() async {
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
    if (_listening) return;
    _listening = true;

    FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n != null) {
        NotificationService.showPush(
          id: m.messageId.hashCode & 0x7fffffff,
          title: n.title ?? 'Vehicle alert',
          body: n.body ?? '',
        );
      }
      onForegroundMessage?.call(m);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((m) {
      final handler = onOpened;
      if (handler != null) {
        handler(m);
      } else {
        pendingOpen = m;
      }
    });

    pendingOpen = await _fcm.getInitialMessage();
  }

  /// After login: ask permission, send the token, keep it fresh.
  static Future<void> registerWithBackend() async {
    try {
      if (PrefsService.notificationsEnabled) {
        await _fcm.requestPermission();
      }
      // Registration tokens, not FIDs: the backend (lib/fcm.ts) sends with
      // `message.token`, and FID mode needs an opt-in that disables tokens.
      // ignore: deprecated_member_use
      final token = await _fcm.getToken();
      if (token != null) await AuthRepo().registerFcmToken(token);
      if (!_refreshListening) {
        _refreshListening = true;
        // ignore: deprecated_member_use
        _fcm.onTokenRefresh.listen((t) => AuthRepo().registerFcmToken(t).catchError((_) {}));
      }
    } catch (e) {
      // Push is best-effort; the Notification screen still lists every alert.
      debugPrint('FCM registration failed: $e');
    }
  }
}
