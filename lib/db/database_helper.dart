import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'seed.dart';

/// Owns the single on-device SQLite database.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'vehicle_tracker.db';
  static const _version = 1;

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, _dbName),
      version: _version,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _createSchema(db);
        await Seeder.seed(db);
      },
    );
  }

  static Future<void> _createSchema(Database db) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE COLLATE NOCASE,
        phone TEXT NOT NULL DEFAULT '',
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE vehicles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        make TEXT NOT NULL,
        model TEXT NOT NULL,
        year INTEGER NOT NULL,
        plate TEXT NOT NULL,
        fuel_type TEXT NOT NULL,
        odometer REAL NOT NULL DEFAULT 0,
        theft_alert_enabled INTEGER NOT NULL DEFAULT 0 CHECK (theft_alert_enabled IN (0, 1)),
        created_at INTEGER NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE refuelings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
        date INTEGER NOT NULL,
        liters REAL NOT NULL,
        price_per_liter REAL NOT NULL,
        total_cost REAL NOT NULL,
        odometer REAL NOT NULL,
        station TEXT NOT NULL DEFAULT ''
      )''');
    batch.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        date INTEGER NOT NULL,
        category TEXT NOT NULL CHECK (category IN ('fuel','service','insurance','toll','parking','repair','other')),
        amount REAL NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        receipt_path TEXT
      )''');
    batch.execute('''
      CREATE TABLE reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        type TEXT NOT NULL,
        due_date INTEGER,
        due_odometer REAL,
        is_done INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE alerts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
        type TEXT NOT NULL,
        message TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE shared_vehicles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
        owner_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        shared_with_email TEXT NOT NULL COLLATE NOCASE,
        role TEXT NOT NULL CHECK (role IN ('viewer','editor')),
        status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted','rejected')),
        created_at INTEGER NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE subscriptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
        plan TEXT NOT NULL DEFAULT 'free' CHECK (plan IN ('free','premium')),
        status TEXT NOT NULL DEFAULT 'active',
        started_at INTEGER NOT NULL,
        expires_at INTEGER
      )''');
    for (final idx in const [
      'CREATE INDEX idx_vehicles_user ON vehicles(user_id)',
      'CREATE INDEX idx_refuelings_vehicle ON refuelings(vehicle_id, date)',
      'CREATE INDEX idx_expenses_vehicle ON expenses(vehicle_id, date)',
      'CREATE INDEX idx_reminders_vehicle ON reminders(vehicle_id)',
      'CREATE INDEX idx_alerts_vehicle ON alerts(vehicle_id, created_at)',
      'CREATE INDEX idx_shared_email ON shared_vehicles(shared_with_email, status)',
      'CREATE INDEX idx_notifications_user ON notifications(user_id, created_at)',
    ]) {
      batch.execute(idx);
    }
    await batch.commit(noResult: true);
  }
}
