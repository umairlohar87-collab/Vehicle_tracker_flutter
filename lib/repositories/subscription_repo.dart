import '../db/database_helper.dart';
import '../models/subscription.dart';

class SubscriptionRepo {
  /// Returns the user's subscription, creating a Free one if missing.
  Future<Subscription> forUser(int userId) async {
    final db = await DatabaseHelper.instance.db;
    var rows = await db.query('subscriptions', where: 'user_id = ?', whereArgs: [userId], limit: 1);
    if (rows.isEmpty) {
      await db.insert('subscriptions', {
        'user_id': userId,
        'plan': 'free',
        'status': 'active',
        'started_at': DateTime.now().millisecondsSinceEpoch,
      });
      rows = await db.query('subscriptions', where: 'user_id = ?', whereArgs: [userId], limit: 1);
    }
    return Subscription.fromMap(rows.first);
  }
}
