import 'package:flutter/foundation.dart';

import '../models/auth_models.dart';
import '../services/api_client.dart';
import '../services/push_service.dart';
import '../services/secure_storage_service.dart';

enum AuthStatus { loading, signedOut, awaitingOtp, signedIn }

/// Manages session restoration, sign-in, sign-up, optional 2FA OTP, and sign-out.
class AuthProvider extends ChangeNotifier {
  final ApiClient apiClient;
  final SecureStorageService storage;
  final PushService? pushService;

  AuthStatus _status = AuthStatus.loading;
  UserProfile? _user;
  Set<String> _permissions = <String>{};
  String? _pendingEmail;
  String? _pendingTempToken;

  AuthProvider({
    required this.apiClient,
    required this.storage,
    this.pushService,
  }) {
    apiClient.onUnauthorized = () {
      clearSession();
    };
  }

  AuthStatus get status => _status;
  UserProfile? get user => _user;
  Set<String> get permissions => _permissions;
  String get serverUrl => apiClient.serverUrl;
  String? get pendingEmail => _pendingEmail;

  bool can(String permission) => _permissions.contains(permission);

  /// Restores saved server URL and token from FlutterSecureStorage on startup.
  Future<void> init() async {
    final savedUrl = await storage.readServerUrl();
    if (savedUrl != null && savedUrl.isNotEmpty) {
      apiClient.setServerUrl(savedUrl);
    }

    final savedToken = await storage.readToken();
    if (savedToken == null || savedToken.isEmpty) {
      _status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }

    apiClient.setToken(savedToken);
    try {
      await refreshMe();
      _status = AuthStatus.signedIn;
      pushService?.registerToken();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await clearSession();
        return;
      }
      // Offline / transient error: keep token and enter signedIn so screens can retry.
      _status = AuthStatus.signedIn;
    } catch (_) {
      _status = AuthStatus.signedIn;
    }
    notifyListeners();
  }

  Future<void> setServerUrl(String url) async {
    apiClient.setServerUrl(url);
    await storage.writeServerUrl(apiClient.serverUrl);
    notifyListeners();
  }

  Future<void> refreshMe() async {
    final json = await apiClient.get('/api/v1/me');
    final me = MeResponse.fromJson(json);
    _user = me.user;
    _permissions = me.permissions;
    notifyListeners();
  }

  /// Signs in via `POST /api/v1/auth/login`.
  ///
  /// The existing Next.js backend returns `{ token, expiresAt, user }` directly.
  /// If a future update returns `requiresTwoFactor: true` without `token`,
  /// transitions to [AuthStatus.awaitingOtp] for OTP verification.
  Future<void> signIn({required String email, required String password}) async {
    final json = await apiClient.post(
      '/api/v1/auth/login',
      body: <String, dynamic>{
        'email': email.trim(),
        'password': password,
      },
      auth: false,
    );

    final res = AuthResponse.fromJson(json);
    if (res.requiresTwoFactor && (res.token == null || res.token!.isEmpty)) {
      _pendingEmail = email.trim();
      _pendingTempToken = res.tempToken;
      _status = AuthStatus.awaitingOtp;
      notifyListeners();
      return;
    }

    if (res.token == null || res.token!.isEmpty) {
      throw const ApiException(
        statusCode: 500,
        message: 'Server did not return an authentication token.',
      );
    }

    await _finishAuth(res.token!);
  }

  /// Creates an organization & owner account via `POST /api/v1/auth/register`.
  Future<void> signUp({
    required String organizationName,
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final json = await apiClient.post(
      '/api/v1/auth/register',
      body: <String, dynamic>{
        'organizationName': organizationName.trim(),
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'confirmPassword': confirmPassword,
      },
      auth: false,
    );

    final res = AuthResponse.fromJson(json);
    if (res.token == null || res.token!.isEmpty) {
      throw const ApiException(
        statusCode: 500,
        message: 'Server did not return an authentication token.',
      );
    }

    await _finishAuth(res.token!);
  }

  /// Verifies 2FA OTP code.
  Future<void> verifyOtp(String code) async {
    // TODO: endpoint missing — vechicle_tracker/vehicle-tracker/app/api/ has no
    // mobile 2FA/OTP verification endpoint; POST /api/v1/auth/login returns the
    // bearer token directly. Kept ready if /api/v1/auth/verify-otp is added later.
    final trimmed = code.trim();
    if (trimmed.length != 6) {
      throw const ApiException(
        statusCode: 422,
        message: 'Enter the 6-digit verification code.',
      );
    }

    throw ApiException(
      statusCode: 501,
      message:
          '2FA OTP endpoint is not available on the backend yet (pending: ${_pendingEmail ?? _pendingTempToken ?? 'session'}).',
    );
  }

  void cancelOtp() {
    _pendingEmail = null;
    _pendingTempToken = null;
    _status = AuthStatus.signedOut;
    notifyListeners();
  }

  Future<void> signOut() async {
    await pushService?.unregisterToken();
    await clearSession();
  }

  Future<void> clearSession() async {
    apiClient.setToken(null);
    await storage.deleteToken();
    _user = null;
    _permissions = <String>{};
    _pendingEmail = null;
    _pendingTempToken = null;
    _status = AuthStatus.signedOut;
    notifyListeners();
  }

  Future<void> _finishAuth(String token) async {
    apiClient.setToken(token);
    await storage.writeToken(token);
    try {
      await refreshMe();
    } catch (_) {
      // Keep token even if /api/v1/me briefly fails; home screen can retry.
    }
    _pendingEmail = null;
    _pendingTempToken = null;
    _status = AuthStatus.signedIn;
    notifyListeners();
    pushService?.registerToken();
  }
}
