import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted key-value persistence using FlutterSecureStorage (Android Keystore).
class SecureStorageService {
  static const String _tokenKey = 'auth_token';
  static const String _serverUrlKey = 'server_url';

  final FlutterSecureStorage _storage;

  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<void> deleteToken() => _storage.delete(key: _tokenKey);

  Future<String?> readServerUrl() => _storage.read(key: _serverUrlKey);

  Future<void> writeServerUrl(String url) =>
      _storage.write(key: _serverUrlKey, value: url);
}
