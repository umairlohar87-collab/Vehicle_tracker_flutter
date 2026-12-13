import 'package:material_ui/material_ui.dart';

import '../services/biometric_service.dart';
import '../services/notification_service.dart';
import '../services/prefs_service.dart';

class SettingsProvider extends ChangeNotifier {
  bool get biometricEnabled => PrefsService.biometricEnabled;
  bool get notificationsEnabled => PrefsService.notificationsEnabled;

  /// Enabling requires a successful biometric check first.
  Future<String?> setBiometric(bool enabled) async {
    if (enabled) {
      if (!await BiometricService.isAvailable()) {
        return 'No biometrics or screen lock set up on this device.';
      }
      final ok = await BiometricService.authenticate('Confirm to enable biometric lock');
      if (!ok) return 'Biometric confirmation failed.';
    }
    await PrefsService.setBiometricEnabled(enabled);
    notifyListeners();
    return null;
  }

  Future<String?> setNotifications(bool enabled) async {
    if (enabled) {
      final granted = await NotificationService.requestPermission();
      if (!granted) return 'Notification permission denied in system settings.';
    } else {
      await NotificationService.cancelAll();
    }
    await PrefsService.setNotificationsEnabled(enabled);
    notifyListeners();
    return null;
  }
}
