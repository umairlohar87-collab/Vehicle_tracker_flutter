import '../models/user.dart';
import '../services/api_client.dart';

class LoginResult {
  final String token;
  final AppUser user;
  const LoginResult(this.token, this.user);
}

class AuthRepo {
  final _api = ApiClient.instance;

  /// Throws [ApiException]: 401 INVALID_CREDENTIALS, 403 PENDING_APPROVAL,
  /// 403 ACCOUNT_REJECTED.
  Future<LoginResult> login(String phone, String password) async {
    final res = await _api.post('/api/auth/login', {'phone': phone, 'password': password}) as Map<String, dynamic>;
    return LoginResult(res['token'] as String, AppUser.fromJson(res['user'] as Map<String, dynamic>));
  }

  /// Creates a PENDING account. Throws [ApiException] PHONE_EXISTS / INVALID_PHONE.
  Future<void> register({required String name, required String phone, required String password}) =>
      _api.post('/api/auth/register', {'name': name, 'phone': phone, 'password': password});

  Future<AppUser> me() async {
    final res = await _api.get('/api/auth/me') as Map<String, dynamic>;
    return AppUser.fromJson(res['user'] as Map<String, dynamic>);
  }

  Future<AppUser> updateProfile({required String name, String? email}) async {
    final res = await _api.patch('/api/auth/me', {
      'name': name,
      'email': (email == null || email.trim().isEmpty) ? null : email.trim(),
    }) as Map<String, dynamic>;
    return AppUser.fromJson(res['user'] as Map<String, dynamic>);
  }

  /// Throws [ApiException] INVALID_CURRENT_PASSWORD.
  Future<void> changePassword(String current, String next) =>
      _api.patch('/api/auth/me', {'currentPassword': current, 'newPassword': next});

  Future<void> registerFcmToken(String token) => _api.post('/api/users/fcm-token', {'token': token});
}
