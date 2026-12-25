import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import '../../models/notification_read_model.dart';

class NotificationDao {
  NotificationDao(this._appDatabase);
  final AppDatabase _appDatabase;
  Future<Database> get _db async => _appDatabase.database;

  Future<Set<String>> getReadIds() async {
    final db = await _db;
    final rows = await db.query('notification_reads', columns: ['notification_id']);
    return rows.map((r) => r['notification_id'] as String).toSet();
  }

  Future<void> markRead(String id) async {
    final db = await _db;
    await db.insert('notification_reads', NotificationReadModel(notificationId: id, readAt: DateTime.now().toIso8601String()).toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> markAllRead(Iterable<String> ids) async {
    final db = await _db;
    final batch = db.batch();
    final now = DateTime.now().toIso8601String();
    for (final id in ids) {
      batch.insert('notification_reads', {'notification_id': id, 'read_at': now}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }
}