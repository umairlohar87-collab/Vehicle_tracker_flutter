import '../db/database_helper.dart';
import '../models/app_notification.dart';

class NotificationRepo {
  Future<List<AppNotification>> listForUser(int userId) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query('notifications',
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'created_at DESC');
    return rows.map(AppNotification.fromMap).toList();
  }

  Future<int> insert(AppNotification n) async {
    final db = await DatabaseHelper.instance.db;
    return db.insert('notifications', n.toMap());
  }

  Future<void> markRead(int id) async {
    final db = await DatabaseHelper.instance.db;
    await db.update('notifications', {'is_read': 1}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markAllRead(int userId) async {
    final db = await DatabaseHelper.instance.db;
    await db.update('notifications', {'is_read': 1},
        where: 'user_id = ? AND is_read = 0', whereArgs: [userId]);
  }
}
