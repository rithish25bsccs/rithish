import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import '../../models/project_model.dart';

class ProjectDao {
  ProjectDao(this._appDatabase);
  final AppDatabase _appDatabase;

  Future<Database> get _db async => _appDatabase.database;

  Future<List<ProjectModel>> getAll() async {
    final db = await _db;
    final rows = await db.query('projects', orderBy: 'updated_at DESC');
    return rows.map(ProjectModel.fromMap).toList();
  }

  Future<ProjectModel?> getById(String id) async {
    final db = await _db;
    final rows = await db.query(
      'projects',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ProjectModel.fromMap(rows.first);
  }

  Future<void> insert(ProjectModel model) async {
    final db = await _db;
    await db.insert('projects', model.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> update(ProjectModel model) async {
    final db = await _db;
    await db.update(
      'projects',
      model.toMap(),
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db;
    await db.delete('projects', where: 'id = ?', whereArgs: [id]);
  }
}
