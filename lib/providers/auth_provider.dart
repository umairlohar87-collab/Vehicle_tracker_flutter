import 'package:material_ui/material_ui.dart';

import '../core/nav.dart';
import '../core/phone.dart';
import '../models/user.dart';
import '../repositories/auth_repo.dart';
import '../services/api_client.dart';
import '../services/notification_service.dart';
import '../services/prefs_service.dart';
import '../services/push_service.dart';
import '../services/session_service.dart';

enum AuthStatus {
  /// Checking /api/health and the stored session.
  unknown,

  /// Backend unreachable: nothing else is reachable until Retry succeeds.
  serviceUnavailable,
  signedOut,
  pendingApproval,
  rejected,
  locked,
  signedIn,
}

class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    _api.onUnreachable = _onUnreachable;
    _api.onUnauthorized = _onUnauthorized;
  }

  final _api = ApiClient.instance;
  final _repo = AuthRepo();

  AuthStatus status = AuthStatus.unknown;
  AppUser? user;

  /// Phone + password kept in memory (never on disk) while the account waits
  /// for approval, so Refresh can retry the login.
  (String, String)? _pendingCredentials;
  String? get pendingPhone => _pendingCredentials?.$1;

  bool _bootstrapping = false;

  void _set(AuthStatus s) {
    if (status == s) return;
    status = s;
    if (s != AuthStatus.signedIn && s != AuthStatus.locked) {
      // Close every pushed screen: only the gate screen may be visible.
      rootNavigatorKey.currentState?.popUntil((r) => r.isFirst);
    }
    notifyListeners();
  }

  void _onUnreachable() {
    if (!_bootstrapping) _set(AuthStatus.serviceUnavailable);
  }

  void _onUnauthorized() {
    if (status == AuthStatus.signedIn || status == AuthStatus.locked) logout();
  }

  /// Startup gate: health check, then auto-login via /api/auth/me.
  Future<void> bootstrap() async {
    _bootstrapping = true;
    status = AuthStatus.unknown;
    notifyListeners();
    try {
      if (!await _api.health()) {
        _set(AuthStatus.serviceUnavailable);
        return;
      }
      final token = await SessionService.readToken();
      if (token == null) {
        _set(_pendingCredentials != null ? AuthStatus.pendingApproval : AuthStatus.signedOut);
        return;
      }
      _api.token = token;
      user = await _repo.me();
      _set(PrefsService.biometricEnabled ? AuthStatus.locked : AuthStatus.signedIn);
      if (status == AuthStatus.signedIn) PushService.registerWithBackend();
    } on BackendUnreachableException {
      _set(AuthStatus.serviceUnavailable);
    } on ApiException catch (e) {
      await _clearSession();
      _set(switch (e.code) {
        'PENDING_APPROVAL' => AuthStatus.pendingApproval,
        'ACCOUNT_REJECTED' => AuthStatus.rejected,
        _ => AuthStatus.signedOut,
      });
    } finally {
      _bootstrapping = false;
    }
  }

  /// "Retry" on the Service unavailable screen.
  Future<void> retry() => bootstrap();

  /// Returns an error message, or null on success.
  Future<String?> login(String phoneInput, String password) async {
    final phone = normalizePkPhone(phoneInput);
    if (phone == null) return 'Enter a valid Pakistani mobile number.';
    try {
      final result = await _repo.login(phone, password);
      await SessionService.saveToken(result.token);
      _api.token = result.token;
      user = result.user;
      _pendingCredentials = null;
      _set(AuthStatus.signedIn);
      PushService.registerWithBackend();
      return null;
    } on ApiException catch (e) {
      switch (e.code) {
        case 'PENDING_APPROVAL':
          _pendingCredentials = (phone, password);
          _set(AuthStatus.pendingApproval);
          return null;
        case 'ACCOUNT_REJECTED':
          _pendingCredentials = null;
          _set(AuthStatus.rejected);
          return null;
        case 'INVALID_CREDENTIALS':
          return 'Incorrect phone number or password.';
        default:
          return e.message;
      }
    } on BackendUnreachableException {
      return null; // the gate screen takes over
    }
  }

  /// Creates a PENDING account and shows the waiting screen.
  Future<String?> signup({required String name, required String phone, required String password}) async {
    final normalized = normalizePkPhone(phone);
    if (normalized == null) return 'Enter a valid Pakistani mobile number.';
    try {
      await _repo.register(name: name.trim(), phone: normalized, password: password);
      _pendingCredentials = (normalized, password);
      _set(AuthStatus.pendingApproval);
      return null;
    } on ApiException catch (e) {
      return e.code == 'PHONE_EXISTS' ? 'An account with this phone number already exists.' : e.message;
    } on BackendUnreachableException {
      return null;
    }
  }

  /// "Refresh" on the pending screen: tries the login again. Returns a
  /// message to show when the account is still pending, else null.
  Future<String?> refreshApproval() async {
    final creds = _pendingCredentials;
    if (creds == null) {
      _set(AuthStatus.signedOut);
      return null;
    }
    final err = await login(creds.$1, creds.$2);
    if (err != null) return err;
    return status == AuthStatus.pendingApproval ? 'Still waiting for admin approval.' : null;
  }

  /// Leave the pending / rejected screen.
  void backToLogin() {
    _pendingCredentials = null;
    _set(AuthStatus.signedOut);
  }

  void unlock() {
    if (user == null) return;
    _set(AuthStatus.signedIn);
    PushService.registerWithBackend();
  }

  Future<void> _clearSession() async {
    await SessionService.clear();
    _api.token = null;
    user = null;
  }

  Future<void> logout() async {
    await _clearSession();
    await NotificationService.cancelAll();
    _pendingCredentials = null;
    _set(AuthStatus.signedOut);
  }

  /// Phone is the login identity and cannot be changed here.
  Future<String?> updateProfile({required String name, required String email}) async {
    if (email.trim().isNotEmpty && !isValidEmail(email)) return 'Enter a valid email';
    try {
      user = await _repo.updateProfile(name: name.trim(), email: email);
      notifyListeners();
      return null;
    } catch (e) {
      return apiErrorMessage(e);
    }
  }

  Future<String?> changePassword(String current, String next) async {
    try {
      await _repo.changePassword(current, next);
      return null;
    } on ApiException catch (e) {
      return e.code == 'INVALID_CURRENT_PASSWORD' ? 'Current password is incorrect.' : e.message;
    } catch (e) {
      return apiErrorMessage(e);
    }
  }

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static bool isValidEmail(String e) => _emailRe.hasMatch(e.trim());
}
