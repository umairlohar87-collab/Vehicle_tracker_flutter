import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'prefs_service.dart';

/// On-device notifications only (no FCM / push server).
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

  static Future<void> init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_notification'),
    );
    await _plugin.initialize(settings: settings);
    _ready = true;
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
    required int reminderId,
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

  static Future<void> cancelReminder(int reminderId) async {
    if (!_ready) return;
    await _plugin.cancel(id: reminderNotificationId(reminderId));
  }

  static Future<void> cancelAll() async {
    if (!_ready) return;
    await _plugin.cancelAll();
  }

  static int reminderNotificationId(int reminderId) => 100000 + reminderId;
}
