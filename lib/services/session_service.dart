import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the backend JWT in the platform keystore. Nothing else about the
/// user is stored on the device; the backend is the source of truth.
class SessionService {
  static const _storage = FlutterSecureStorage();
  static const _kToken = 'api_token';
  static const _kLegacyUserId = 'session_user_id';

  static Future<void> saveToken(String token) => _storage.write(key: _kToken, value: token);

  static Future<String?> readToken() async {
    try {
      return await _storage.read(key: _kToken);
    } catch (_) {
      // Keystore can be invalidated (e.g. after restoring a backup).
      await clear();
      return null;
    }
  }

  static Future<void> clear() async {
    await _storage.delete(key: _kToken);
    await _storage.delete(key: _kLegacyUserId); // offline-era session
  }
}
