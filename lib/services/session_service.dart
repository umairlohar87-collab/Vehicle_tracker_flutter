import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the logged-in user id in the platform keystore.
class SessionService {
  static const _storage = FlutterSecureStorage();
  static const _kUserId = 'session_user_id';

  static Future<void> save(int userId) => _storage.write(key: _kUserId, value: '$userId');

  static Future<int?> read() async {
    try {
      final v = await _storage.read(key: _kUserId);
      return v == null ? null : int.tryParse(v);
    } catch (_) {
      // Keystore can be invalidated (e.g. after restoring a backup).
      await clear();
      return null;
    }
  }

  static Future<void> clear() => _storage.delete(key: _kUserId);
}
