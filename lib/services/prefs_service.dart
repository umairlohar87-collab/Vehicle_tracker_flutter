import 'package:shared_preferences/shared_preferences.dart';

/// Device-level settings (not tied to the database).
class PrefsService {
  static late SharedPreferences _p;

  static Future<void> init() async => _p = await SharedPreferences.getInstance();

  static bool get biometricEnabled => _p.getBool('biometric_enabled') ?? false;
  static Future<void> setBiometricEnabled(bool v) => _p.setBool('biometric_enabled', v);

  static bool get notificationsEnabled => _p.getBool('notifications_enabled') ?? true;
  static Future<void> setNotificationsEnabled(bool v) => _p.setBool('notifications_enabled', v);
}
