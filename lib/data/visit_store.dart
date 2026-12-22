import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'visit.dart';

class VisitStore {
  VisitStore(this.db);
  final Database db;

  static Future<VisitStore> open({
    DatabaseFactory? factory,
    String? databasePath,
  }) async {
    final driver = factory ?? databaseFactory;
    final location =
        databasePath ??
        path.join(await driver.getDatabasesPath(), 'shoptrail.db');
    final db = await driver.openDatabase(
      location,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE visits (
              id TEXT PRIMARY KEY,
              shop_name TEXT NOT NULL,
              outcome TEXT NOT NULL,
              note TEXT NOT NULL,
              created_at INTEGER NOT NULL,
              synced_at INTEGER,
              attempts INTEGER NOT NULL DEFAULT 0,
              next_attempt_at INTEGER,
              last_error TEXT
            )
          ''');
          await db.execute(
            'CREATE INDEX visits_queue ON visits(synced_at, next_attempt_at)',
          );
          // This is the LOCAL demo endpoint's receipt store, not a cloud backup.
          await db.execute('''
            CREATE TABLE stub_receipts (
              visit_id TEXT PRIMARY KEY,
              payload TEXT NOT NULL,
              received_at INTEGER NOT NULL
            )
          ''');
        },
      ),
    );
    return VisitStore(db);
  }

  // The visit itself is the outbox entry: one atomic insert saves both.
  Future<void> save(Visit visit) async {
    await db.insert('visits', visit.toMap());
  }

  Future<List<Visit>> today(DateTime now) async {
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 1);
    final rows = await db.query(
      'visits',
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Visit.fromMap).toList();
  }

  Future<List<Visit>> due(DateTime now, {bool force = false}) async {
    final rows = await db.query(
      'visits',
      where: force
          ? 'synced_at IS NULL'
          : 'synced_at IS NULL AND '
                '(next_attempt_at IS NULL OR next_attempt_at <= ?)',
      whereArgs: force ? null : [now.millisecondsSinceEpoch],
      orderBy: 'created_at ASC',
    );
    return rows.map(Visit.fromMap).toList();
  }

  Future<int> pendingCount() async =>
      Sqflite.firstIntValue(
        await db.rawQuery(
          'SELECT COUNT(*) FROM visits WHERE synced_at IS NULL',
        ),
      ) ??
      0;

  Future<void> acknowledge(String id, DateTime now) async {
    await db.update(
      'visits',
      {
        'synced_at': now.millisecondsSinceEpoch,
        'next_attempt_at': null,
        'last_error': null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> recordFailure(
    String id,
    int attempts,
    DateTime nextAttempt,
    String message,
  ) async {
    await db.update(
      'visits',
      {
        'attempts': attempts,
        'next_attempt_at': nextAttempt.millisecondsSinceEpoch,
        'last_error': message,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> close() => db.close();
}
