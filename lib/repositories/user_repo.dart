import '../db/database_helper.dart';
import '../models/user.dart';

class UserRepo {
  Future<AppUser?> findByEmail(String email) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query('users',
        where: 'email = ? COLLATE NOCASE', whereArgs: [email.trim()], limit: 1);
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<AppUser?> findById(int id) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  /// Creates the user plus their Free subscription in one transaction.
  Future<int> create({
    required String name,
    required String email,
    required String phone,
    required String passwordHash,
    required String salt,
  }) async {
    final db = await DatabaseHelper.instance.db;
    final now = DateTime.now().millisecondsSinceEpoch;
    return db.transaction((txn) async {
      final id = await txn.insert('users', {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.trim(),
        'password_hash': passwordHash,
        'salt': salt,
        'created_at': now,
      });
      await txn.insert('subscriptions', {
        'user_id': id,
        'plan': 'free',
        'status': 'active',
        'started_at': now,
      });
      return id;
    });
  }

  Future<void> updateProfile(int id, {required String name, required String email, required String phone}) async {
    final db = await DatabaseHelper.instance.db;
    await db.update(
      'users',
      {'name': name.trim(), 'email': email.trim().toLowerCase(), 'phone': phone.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updatePassword(int id, {required String passwordHash, required String salt}) async {
    final db = await DatabaseHelper.instance.db;
    await db.update('users', {'password_hash': passwordHash, 'salt': salt},
        where: 'id = ?', whereArgs: [id]);
  }
}
