import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import '../../models/activity_progress_update_model.dart';
import '../../models/daily_activity_model.dart';
import '../../models/daily_report_model.dart';
import '../../models/material_item_model.dart';
import '../../models/material_usage_model.dart';
import '../../models/site_observation_model.dart';
import '../../models/site_photo_model.dart';
import '../../models/worker_attendance_model.dart';
import '../../models/worker_model.dart';
import '../../models/workforce_entry_model.dart';

class ProjectRecordDao {
  ProjectRecordDao(this._appDatabase);
  final AppDatabase _appDatabase;

  Future<Database> get _db async => _appDatabase.database;

  // Daily activities
  Future<List<DailyActivityModel>> getActivities(String projectId) async {
    final db = await _db;
    final rows = await db.query(
      'daily_activities',
      where: 'project_id = ?',
      whereArgs: [projectId],
      orderBy: 'activity_date DESC, updated_at DESC',
    );
    return rows.map(DailyActivityModel.fromMap).toList();
  }

  Future<List<DailyActivityModel>> getAllActivities() async {
    final db = await _db;
    final rows = await db.query('daily_activities', orderBy: 'activity_date DESC, updated_at DESC');
    return rows.map(DailyActivityModel.fromMap).toList();
  }

  Future<void> insertActivity(DailyActivityModel model) async {
    final db = await _db;
    await db.insert('daily_activities', model.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateActivity(DailyActivityModel model) async {
    final db = await _db;
    await db.update('daily_activities', model.toMap(), where: 'id = ?', whereArgs: [model.id]);
  }

  Future<void> deleteActivity(String id) async {
    final db = await _db;
    await db.delete('daily_activities', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> insertActivityProgressUpdate(ActivityProgressUpdateModel model) async {
    final db = await _db;
    await db.insert('activity_progress_updates', model.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<ActivityProgressUpdateModel>> getActivityProgressUpdates(String activityId) async {
    final db = await _db;
    final rows = await db.query(
      'activity_progress_updates',
      where: 'activity_id = ?',
      whereArgs: [activityId],
      orderBy: 'changed_at DESC',
    );
    return rows.map(ActivityProgressUpdateModel.fromMap).toList();
  }

  Future<List<WorkforceEntryModel>> getWorkforceEntries(String projectId) async {
    final db = await _db;
    final rows = await db.query(
      'workforce_entries',
      where: 'project_id = ?',
      whereArgs: [projectId],
      orderBy: 'entry_date DESC',
    );
    return rows.map(WorkforceEntryModel.fromMap).toList();
  }

  Future<List<MaterialUsageModel>> getMaterialUsage(String projectId) async {
    final db = await _db;
    final rows = await db.query(
      'material_usage',
      where: 'project_id = ?',
      whereArgs: [projectId],
      orderBy: 'usage_date DESC, created_at DESC',
    );
    return rows.map(MaterialUsageModel.fromMap).toList();
  }

  Future<List<MaterialUsageModel>> getAllMaterialUsage() async {
    final db = await _db;
    final rows = await db.query('material_usage', orderBy: 'usage_date DESC, created_at DESC');
    return rows.map(MaterialUsageModel.fromMap).toList();
  }

  Future<void> insertMaterialUsage(MaterialUsageModel model) async {
    final db = await _db;
    await db.insert('material_usage', model.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteMaterialUsage(String id) async {
    final db = await _db;
    await db.delete('material_usage', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SitePhotoModel>> getSitePhotos(String projectId) async {
    final db = await _db;
    final rows = await db.query(
      'site_photos',
      where: 'project_id = ?',
      whereArgs: [projectId],
      orderBy: 'captured_at DESC, created_at DESC',
    );
    return rows.map(SitePhotoModel.fromMap).toList();
  }

  Future<List<SitePhotoModel>> getAllSitePhotos() async {
    final db = await _db;
    final rows = await db.query('site_photos', orderBy: 'captured_at DESC, created_at DESC');
    return rows.map(SitePhotoModel.fromMap).toList();
  }

  Future<void> insertSitePhoto(SitePhotoModel model) async {
    final db = await _db;
    await db.insert('site_photos', model.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteSitePhoto(String id) async {
    final db = await _db;
    await db.delete('site_photos', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<DailyReportModel>> getDailyReports(String projectId) async {
    final db = await _db;
    final rows = await db.query(
      'daily_reports',
      where: 'project_id = ?',
      whereArgs: [projectId],
      orderBy: 'report_date DESC, created_at DESC',
    );
    return rows.map(DailyReportModel.fromMap).toList();
  }

  Future<List<DailyReportModel>> getAllDailyReports() async {
    final db = await _db;
    final rows = await db.query('daily_reports', orderBy: 'report_date DESC, created_at DESC');
    return rows.map(DailyReportModel.fromMap).toList();
  }

  Future<DailyReportModel?> getDailyReportByProjectDate({
    required String projectId,
    required String reportDate, // yyyy-mm-dd
  }) async {
    final db = await _db;
    final rows = await db.query(
      'daily_reports',
      where: 'project_id = ? AND report_date = ?',
      whereArgs: [projectId, reportDate],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DailyReportModel.fromMap(rows.first);
  }

  Future<void> insertDailyReport(DailyReportModel model) async {
    final db = await _db;
    await db.insert('daily_reports', model.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateDailyReport(DailyReportModel model) async {
    final db = await _db;
    await db.update('daily_reports', model.toMap(), where: 'id = ?', whereArgs: [model.id]);
  }

  Future<void> deleteDailyReport(String id) async {
    final db = await _db;
    await db.delete('daily_reports', where: 'id = ?', whereArgs: [id]);
  }

  // Workers (master registry)
  Future<List<WorkerModel>> getWorkers() async {
    final db = await _db;
    final rows = await db.query('workers', orderBy: 'updated_at DESC, full_name ASC');
    return rows.map(WorkerModel.fromMap).toList();
  }

  Future<void> insertWorker(WorkerModel model) async {
    final db = await _db;
    await db.insert('workers', model.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateWorker(WorkerModel model) async {
    final db = await _db;
    await db.update('workers', model.toMap(), where: 'id = ?', whereArgs: [model.id]);
  }

  Future<void> deleteWorker(String id) async {
    final db = await _db;
    await db.delete('workers', where: 'id = ?', whereArgs: [id]);
  }
  // Worker attendance
  Future<List<WorkerAttendanceModel>> getAttendanceForProjectDate({
    required String projectId,
    required String date, // yyyy-mm-dd
  }) async {
    final db = await _db;
    final rows = await db.query(
      'worker_attendance',
      where: 'project_id = ? AND attendance_date = ?',
      whereArgs: [projectId, date],
      orderBy: 'updated_at DESC',
    );
    return rows.map(WorkerAttendanceModel.fromMap).toList();
  }

  Future<List<WorkerAttendanceModel>> getAttendanceForDate(String date) async {
    final db = await _db;
    final rows = await db.query(
      'worker_attendance',
      where: 'attendance_date = ?',
      whereArgs: [date],
      orderBy: 'updated_at DESC',
    );
    return rows.map(WorkerAttendanceModel.fromMap).toList();
  }

  Future<List<WorkerAttendanceModel>> getAllAttendance() async {
    final db = await _db;
    final rows = await db.query('worker_attendance', orderBy: 'attendance_date DESC, updated_at DESC');
    return rows.map(WorkerAttendanceModel.fromMap).toList();
  }

  Future<List<WorkerAttendanceModel>> getAttendanceForWorker(String workerId) async {
    final db = await _db;
    final rows = await db.query(
      'worker_attendance',
      where: 'worker_id = ?',
      whereArgs: [workerId],
      orderBy: 'attendance_date DESC, updated_at DESC',
    );
    return rows.map(WorkerAttendanceModel.fromMap).toList();
  }

  Future<void> upsertAttendance(WorkerAttendanceModel model) async {
    final db = await _db;
    await db.insert(
      'worker_attendance',
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace, // supports edit + prevents duplicate by UNIQUE key
    );
  }

  Future<void> deleteAttendance(String id) async {
    final db = await _db;
    await db.delete('worker_attendance', where: 'id = ?', whereArgs: [id]);
  }
  // Material inventory
  Future<List<MaterialItemModel>> getMaterialItems() async {
    final db = await _db;
    final rows = await db.query('material_items', orderBy: 'updated_at DESC, name ASC');
    return rows.map(MaterialItemModel.fromMap).toList();
  }

  Future<void> insertMaterialItem(MaterialItemModel model) async {
    final db = await _db;
    await db.insert('material_items', model.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateMaterialItem(MaterialItemModel model) async {
    final db = await _db;
    await db.update('material_items', model.toMap(), where: 'id = ?', whereArgs: [model.id]);
  }

  Future<void> deleteMaterialItem(String id) async {
    final db = await _db;
    await db.delete('material_items', where: 'id = ?', whereArgs: [id]);
  }
  // Site observations / updates
  Future<List<SiteObservationModel>> getAllObservations() async {
    final db = await _db;
    final rows = await db.query('site_observations', orderBy: 'observed_at DESC, updated_at DESC');
    return rows.map(SiteObservationModel.fromMap).toList();
  }

  Future<List<SiteObservationModel>> getObservationsByProject(String projectId) async {
    final db = await _db;
    final rows = await db.query('site_observations', where: 'project_id = ?', whereArgs: [projectId], orderBy: 'observed_at DESC, updated_at DESC');
    return rows.map(SiteObservationModel.fromMap).toList();
  }

  Future<void> insertObservation(SiteObservationModel model) async {
    final db = await _db;
    await db.insert('site_observations', model.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateObservation(SiteObservationModel model) async {
    final db = await _db;
    await db.update('site_observations', model.toMap(), where: 'id = ?', whereArgs: [model.id]);
  }

  Future<void> deleteObservation(String id) async {
    final db = await _db;
    await db.delete('site_observations', where: 'id = ?', whereArgs: [id]);
  }}
