import '../models/expense.dart';
import '../services/api_client.dart';

class ExpenseRepo {
  final _api = ApiClient.instance;

  Future<List<Expense>> list() async {
    final res = await _api.get('/api/expenses') as Map<String, dynamic>;
    return [for (final e in res['expenses'] as List) Expense.fromJson(e as Map<String, dynamic>)];
  }

  Future<void> insert(Expense e) => _api.post('/api/expenses', e.toJson());

  Future<void> delete(String id) => _api.delete('/api/expenses/$id');
}
