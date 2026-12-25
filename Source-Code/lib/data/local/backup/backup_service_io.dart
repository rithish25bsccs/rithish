import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import 'backup_service_models.dart';

class BackupService {
  BackupService(this._appDatabase);
  final AppDatabase _appDatabase;

  static const _backupFormat = 'sitesupervisor.backup';
  static const _backupVersion = 1;

  static const List<String> _tablesInDeleteOrder = [
    'activity_progress_updates',
    'worker_attendance',
    'material_usage',
    'site_photos',
    'daily_reports',
    'site_observations',
    'daily_activities',
    'workforce_entries',
    'workers',
    'materials_inventory',
    'notification_reads',
    'projects',
  ];

  static const List<String> _tablesInInsertOrder = [
    'projects',
    'materials_inventory',
    'workers',
    'workforce_entries',
    'daily_activities',
    'site_observations',
    'daily_reports',
    'site_photos',
    'material_usage',
    'worker_attendance',
    'activity_progress_updates',
    'notification_reads',
  ];

  Future<List<BackupFileInfo>> listBackups({int limit = 10}) async {
    final dir = await getApplicationDocumentsDirectory();
    final backupsDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupsDir.exists()) return const [];
    final files = backupsDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.json'))
        .toList();
    files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    return files.take(limit).map((file) {
      return BackupFileInfo(
        name: p.basename(file.path),
        path: file.path,
        modified: file.existsSync() ? file.statSync().modified.toLocal() : null,
      );
    }).toList();
  }

  Future<BackupFileInfo> exportBackup({String? prefix}) async {
    final db = await _appDatabase.database;
    final data = <String, Object?>{};
    for (final table in _tablesInInsertOrder) {
      if (!await _tableExists(db, table)) {
        data[table] = <Object?>[];
        continue;
      }
      final rows = await db.query(table);
      data[table] = rows
          .map((r) => r.map((k, v) => MapEntry(k, _normalizeValue(v))))
          .toList();
    }

    final payload = <String, Object?>{
      'format': _backupFormat,
      'version': _backupVersion,
      'app': 'SiteSupervisor',
      'exportedAt': DateTime.now().toIso8601String(),
      'tables': data,
    };

    final dir = await getApplicationDocumentsDirectory();
    final backupsDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupsDir.exists()) await backupsDir.create(recursive: true);
    final ts = DateTime.now();
    final name =
        '${prefix ?? 'sitesupervisor_backup'}_${ts.year}${_two(ts.month)}${_two(ts.day)}_${_two(ts.hour)}${_two(ts.minute)}${_two(ts.second)}.json';
    final file = File(p.join(backupsDir.path, name));
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
    return BackupFileInfo(
      name: name,
      path: file.path,
      modified: file.existsSync() ? file.statSync().modified.toLocal() : null,
    );
  }

  Future<BackupFileInfo> exportBackupToPath(String targetPath) async {
    final temp = await exportBackup(prefix: 'sitesupervisor_export');
    final target = File(targetPath);
    await target.parent.create(recursive: true);
    await File(temp.path).copy(target.path);
    return BackupFileInfo(
      name: p.basename(target.path),
      path: target.path,
      modified: target.existsSync() ? target.statSync().modified.toLocal() : null,
    );
  }

  Future<Map<String, int>> inspectBackupFile(String path) async {
    final payload = await _readAndValidatePayload(path);
    final tables = payload['tables'] as Map;
    final counts = <String, int>{};
    for (final entry in tables.entries) {
      counts[entry.key.toString()] = (entry.value as List).length;
    }
    return counts;
  }

  Future<void> restoreFromFile(
    String path, {
    bool createPreRestoreBackup = true,
  }) async {
    final payload = await _readAndValidatePayload(path);
    final tables = payload['tables'] as Map;

    if (createPreRestoreBackup) {
      await exportBackup(prefix: 'pre_restore_backup');
    }

    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      for (final table in _tablesInDeleteOrder) {
        if (await _tableExistsTxn(txn, table)) {
          await txn.delete(table);
        }
      }

      for (final table in _tablesInInsertOrder) {
        final rows = (tables[table] as List?) ?? const [];
        if (!await _tableExistsTxn(txn, table)) continue;
        final columns = await _tableColumnsTxn(txn, table);
        for (final row in rows) {
          final map = Map<String, Object?>.from(row as Map);
          final filtered = <String, Object?>{};
          for (final entry in map.entries) {
            if (columns.contains(entry.key)) {
              filtered[entry.key] = _normalizeValue(entry.value);
            }
          }
          if (filtered.isEmpty) continue;
          await txn.insert(
            table,
            filtered,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  Future<Map<String, Object?>> _readAndValidatePayload(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw BackupException('Backup file was not found.');
    }
    final raw = await file.readAsString();
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw BackupException('Backup file is invalid.');
    }
    final map = Map<String, Object?>.from(decoded);
    if (map['format'] != _backupFormat) {
      throw BackupException('This file is not a valid SiteSupervisor backup.');
    }
    final version = map['version'];
    if (version is! int || version < 1 || version > _backupVersion) {
      throw BackupException('Backup version is not supported.');
    }
    final tables = map['tables'];
    if (tables is! Map) {
      throw BackupException('Backup data is missing or invalid.');
    }

    for (final entry in tables.entries) {
      final key = entry.key.toString();
      if (!_tablesInInsertOrder.contains(key)) {
        throw BackupException('Backup contains unsupported data section: $key');
      }
      final value = entry.value;
      if (value is! List) {
        throw BackupException('Backup table "$key" is invalid.');
      }
      for (final row in value) {
        if (row is! Map) {
          throw BackupException('Backup table "$key" contains an invalid record.');
        }
        for (final rk in row.keys) {
          if (rk is! String || rk.trim().isEmpty) {
            throw BackupException('Backup table "$key" contains an invalid field.');
          }
        }
      }
    }

    for (final t in _tablesInInsertOrder) {
      tables.putIfAbsent(t, () => <Object?>[]);
    }

    return map;
  }

  Future<int> countLocalRecords() async {
    final db = await _appDatabase.database;
    var total = 0;
    for (final table in _tablesInInsertOrder) {
      if (!await _tableExists(db, table)) continue;
      final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
      final v = rows.first['c'];
      total += (v is int) ? v : (v as num?)?.toInt() ?? 0;
    }
    return total;
  }

  Future<Map<String, int>> tableCounts() async {
    final db = await _appDatabase.database;
    final counts = <String, int>{};
    for (final table in _tablesInInsertOrder) {
      if (!await _tableExists(db, table)) {
        counts[table] = 0;
        continue;
      }
      final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
      final v = rows.first['c'];
      counts[table] = (v is int) ? v : (v as num?)?.toInt() ?? 0;
    }
    return counts;
  }

  Future<void> clearAllLocalData({bool createBackupFirst = true}) async {
    if (createBackupFirst) {
      await exportBackup(prefix: 'pre_clear_backup');
    }
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      for (final table in _tablesInDeleteOrder) {
        if (await _tableExistsTxn(txn, table)) {
          await txn.delete(table);
        }
      }
    });
  }

  Future<bool> _tableExists(Database db, String table) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
      [table],
    );
    return rows.isNotEmpty;
  }

  Future<bool> _tableExistsTxn(Transaction txn, String table) async {
    final rows = await txn.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
      [table],
    );
    return rows.isNotEmpty;
  }

  Future<Set<String>> _tableColumnsTxn(Transaction txn, String table) async {
    final rows = await txn.rawQuery('PRAGMA table_info($table)');
    return rows.map((r) => r['name'].toString()).toSet();
  }

  static Object? _normalizeValue(Object? value) {
    if (value == null || value is num || value is String || value is bool) {
      return value;
    }
    return value.toString();
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}
