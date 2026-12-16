import '../models/reminder.dart';
import '../services/api_client.dart';

class ReminderRepo {
  final _api = ApiClient.instance;

  Future<List<Reminder>> list() async {
    final res = await _api.get('/api/reminders') as Map<String, dynamic>;
    return [for (final r in res['reminders'] as List) Reminder.fromJson(r as Map<String, dynamic>)];
  }

  Future<String> insert(Reminder r) async {
    final res = await _api.post('/api/reminders', r.toJson()) as Map<String, dynamic>;
    return (res['reminder'] as Map<String, dynamic>)['id'] as String;
  }

  Future<void> setDone(String id, bool done) => _api.patch('/api/reminders/$id', {'isDone': done});

  Future<void> delete(String id) => _api.delete('/api/reminders/$id');
}
