import '../models/admin_user.dart';
import '../services/api_client.dart';

/// Admin-only endpoints; the backend answers 403 for anyone else.
class AdminRepo {
  final _api = ApiClient.instance;

  /// [status]: PENDING | APPROVED | REJECTED | ALL
  Future<List<AdminUser>> users(String status) async {
    final res = await _api.get('/api/admin/users', query: {'status': status}) as Map<String, dynamic>;
    return [for (final u in res['users'] as List) AdminUser.fromJson(u as Map<String, dynamic>)];
  }

  Future<void> approve(String id) => _api.post('/api/admin/users/$id/approve');

  Future<void> reject(String id) => _api.post('/api/admin/users/$id/reject');
}
