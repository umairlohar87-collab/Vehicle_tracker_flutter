import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'prefs_service.dart';

/// Local notifications: reminder scheduling and foreground alert display.
/// Remote alerts arrive through FCM (see push_service.dart).
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const _alertsChannel = AndroidNotificationDetails(
    'vehicle_alerts',
    'Vehicle alerts',
    channelDescription: 'Ignition and theft alerts',
    importance: Importance.max,
    priority: Priority.high,
  );
  static const _remindersChannel = AndroidNotificationDetails(
    'reminders',
    'Reminders',
    channelDescription: 'Maintenance and renewal reminders',
    importance: Importance.high,
    priority: Priority.high,
  );

  /// Channel used by backend FCM pushes (lib/fcm.ts sends channel_id "alerts").
  static const _fcmChannel = AndroidNotificationDetails(
    'alerts',
    'Vehicle alerts (push)',
    channelDescription: 'Theft, ignition and geofence alerts from the server',
    importance: Importance.max,
    priority: Priority.high,
  );

  static Future<void> init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_notification'),
    );
    await _plugin.initialize(settings: settings);
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      'alerts',
      'Vehicle alerts (push)',
      description: 'Theft, ignition and geofence alerts from the server',
      importance: Importance.max,
    ));
    _ready = true;
  }

  /// Shows a pushed alert while the app is in the foreground (FCM does not
  /// display notification messages itself in that case).
  static Future<void> showPush({required int id, required String title, required String body}) async {
    if (!_ready || !PrefsService.notificationsEnabled) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: _fcmChannel),
    );
  }

  /// Android 13+ runtime permission. Safe to call repeatedly.
  static Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  static Future<void> showAlert({required int id, required String title, required String body}) async {
    if (!_ready || !PrefsService.notificationsEnabled) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: _alertsChannel),
    );
  }

  /// Schedules a reminder notification one day before [due] at 9:00.
  /// If that moment has passed but [due] is still ahead and [isNew] is true
  /// (reminder just created), fires in 1 minute instead.
  static Future<void> scheduleReminder({
    required String reminderId,
    required String title,
    required String body,
    required DateTime due,
    bool isNew = false,
  }) async {
    if (!_ready || !PrefsService.notificationsEnabled) return;
    final now = DateTime.now();
    var at = DateTime(due.year, due.month, due.day, 9).subtract(const Duration(days: 1));
    if (!at.isAfter(now)) {
      if (!isNew || !DateTime(due.year, due.month, due.day, 23, 59).isAfter(now)) return;
      at = now.add(const Duration(minutes: 1));
    }
    await _plugin.zonedSchedule(
      id: reminderNotificationId(reminderId),
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: const NotificationDetails(android: _remindersChannel),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  static Future<void> cancelReminder(String reminderId) async {
    if (!_ready) return;
    await _plugin.cancel(id: reminderNotificationId(reminderId));
  }

  static Future<void> cancelAll() async {
    if (!_ready) return;
    await _plugin.cancelAll();
  }

  /// Stable notification id for a reminder (FNV-1a of its cuid), so
  /// rescheduling replaces rather than duplicates.
  static int reminderNotificationId(String reminderId) => 100000 + (stableHash(reminderId) % 1000000000);

  static int stableHash(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0x7fffffff;
    }
    return h;
  }
}
