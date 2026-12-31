import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/models/daily_log.dart';

/// Stateless wrapper around the local SQLite database (`sqflite`).
class DatabaseService {
  DatabaseService({this.dbFileName = 'antic_tracker.db'});

  final String dbFileName;
  Database? _database;

  Future<Database> _getDb() async {
    if (_database != null) return _database!;

    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, dbFileName);
    _database = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE daily_logs (
            date_key  TEXT PRIMARY KEY,
            passed_at TEXT NOT NULL,
            note      TEXT
          )
        ''');
      },
    );
    return _database!;
  }

  Future<List<DailyLog>> getAllLogs() async {
    final db = await _getDb();
    final rows = await db.query('daily_logs', orderBy: 'date_key DESC');
    return rows.map(DailyLog.fromMap).toList();
  }

  Future<void> upsertLog(DailyLog log) async {
    final db = await _getDb();
    await db.insert(
      'daily_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteLog(String dateKey) async {
    final db = await _getDb();
    await db.delete(
      'daily_logs',
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
  }

  Future<void> clearAllLogs() async {
    final db = await _getDb();
    await db.delete('daily_logs');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
