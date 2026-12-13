import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../models/user.dart';
import '../repositories/user_repo.dart';
import '../services/notification_service.dart';
import '../services/password_hasher.dart';
import '../services/prefs_service.dart';
import '../services/session_service.dart';

enum AuthStatus { unknown, signedOut, awaitingOtp, locked, signedIn }

class AuthProvider extends ChangeNotifier {
  final _users = UserRepo();

  AuthStatus status = AuthStatus.unknown;
  AppUser? user;

  /// Credentials passed, waiting for the OTP step.
  AppUser? _pendingUser;
  AppUser? get pendingUser => _pendingUser;

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static bool isValidEmail(String e) => _emailRe.hasMatch(e.trim());

  /// Auto-login from the stored session.
  Future<void> bootstrap() async {
    final id = await SessionService.read();
    final u = id == null ? null : await _users.findById(id);
    if (u == null) {
      await SessionService.clear();
      status = AuthStatus.signedOut;
    } else {
      user = u;
      status = PrefsService.biometricEnabled ? AuthStatus.locked : AuthStatus.signedIn;
    }
    notifyListeners();
  }

  /// Returns an error message, or null on success (then OTP is required).
  Future<String?> login(String email, String password) async {
    final u = await _users.findByEmail(email);
    if (u == null || !PasswordHasher.verify(password, u.salt, u.passwordHash)) {
      return 'Incorrect email or password.';
    }
    _pendingUser = u;
    status = AuthStatus.awaitingOtp;
    notifyListeners();
    return null;
  }

  Future<String?> signup({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (await _users.findByEmail(email) != null) {
      return 'An account with this email already exists.';
    }
    final salt = PasswordHasher.newSalt();
    final id = await _users.create(
      name: name,
      email: email,
      phone: phone,
      passwordHash: PasswordHasher.hash(password, salt),
      salt: salt,
    );
    _pendingUser = await _users.findById(id);
    status = AuthStatus.awaitingOtp;
    notifyListeners();
    return null;
  }

  Future<String?> verifyOtp(String code) async {
    final u = _pendingUser;
    if (u == null) return 'Session expired. Please log in again.';
    if (code.trim() != kDemoOtp) return 'Invalid code. Use $kDemoOtp.';
    await SessionService.save(u.id);
    user = u;
    _pendingUser = null;
    status = AuthStatus.signedIn;
    notifyListeners();
    return null;
  }

  void cancelOtp() {
    _pendingUser = null;
    status = AuthStatus.signedOut;
    notifyListeners();
  }

  void unlock() {
    if (user == null) return;
    status = AuthStatus.signedIn;
    notifyListeners();
  }

  Future<void> logout() async {
    await SessionService.clear();
    await NotificationService.cancelAll();
    user = null;
    _pendingUser = null;
    status = AuthStatus.signedOut;
    notifyListeners();
  }

  Future<String?> updateProfile({required String name, required String email, required String phone}) async {
    final u = user!;
    final other = await _users.findByEmail(email);
    if (other != null && other.id != u.id) return 'That email is used by another account.';
    await _users.updateProfile(u.id, name: name, email: email, phone: phone);
    user = await _users.findById(u.id);
    notifyListeners();
    return null;
  }

  Future<String?> changePassword(String current, String next) async {
    final u = user!;
    if (!PasswordHasher.verify(current, u.salt, u.passwordHash)) return 'Current password is incorrect.';
    final salt = PasswordHasher.newSalt();
    await _users.updatePassword(u.id, passwordHash: PasswordHasher.hash(next, salt), salt: salt);
    user = await _users.findById(u.id);
    notifyListeners();
    return null;
  }
}
