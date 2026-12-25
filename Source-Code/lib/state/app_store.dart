import 'package:flutter/foundation.dart';

import '../data/local/dao/project_dao.dart';
import '../data/local/dao/project_record_dao.dart';
import '../data/local/db/app_database.dart';
import '../data/models/activity_progress_update_model.dart';
import '../data/models/daily_activity_model.dart';
import '../data/models/daily_report_model.dart';
import '../data/models/material_item_model.dart';
import '../data/models/material_usage_model.dart';
import '../data/models/site_observation_model.dart';
import '../data/models/site_photo_model.dart';
import '../data/models/worker_attendance_model.dart';
import '../data/models/worker_model.dart';
import '../data/repositories/project_repository_impl.dart';
import '../domain/entities/activity_progress_update.dart';
import '../domain/entities/daily_activity.dart';
import '../domain/entities/daily_report.dart';
import '../domain/entities/material_item.dart';
import '../domain/entities/material_usage.dart';
import '../domain/entities/project.dart';
import '../domain/entities/site_observation.dart';
import '../domain/entities/site_photo.dart';
import '../domain/entities/worker.dart';
import '../domain/entities/worker_attendance.dart';
import '../domain/entities/workforce_entry.dart';
import '../domain/entities/app_notification.dart';
import '../data/local/dao/notification_dao.dart';
import '../domain/enums/project_status.dart';
import '../domain/repositories/project_repository.dart';

class ProjectOverviewData {
  const ProjectOverviewData({
    required this.activities,
    required this.workforceEntries,
    required this.materialUsage,
    required this.photos,
    required this.reports,
    this.observations = const [],
  });

  final List<DailyActivity> activities;
  final List<WorkforceEntry> workforceEntries;
  final List<MaterialUsage> materialUsage;
  final List<SitePhoto> photos;
  final List<DailyReport> reports;
  final List<SiteObservation> observations;

  int get completedActivities => activities.where((a) => a.isCompleted).length;
  int get pendingActivities => activities.where((a) => a.isPending).length;
  int get delayedActivities => activities.where((a) => a.isDelayed).length;

  int get totalPresent => workforceEntries.fold<int>(0, (sum, e) => sum + e.presentCount);
  int get totalAbsent => workforceEntries.fold<int>(0, (sum, e) => sum + e.absentCount);
  int get totalWorkforce => totalPresent + totalAbsent;

  /// Project progress calculation (clearly defined):
  /// Overall progress % = average of task completionPercent values for all tasks in the project.
  /// - not started = 0% (default)
  /// - in progress/delayed = supervisor-entered percent (0-99 typical)
  /// - completed = 100%
  /// If there are no tasks, progress is 0%.
  double get overallProgressPercent {
    if (activities.isEmpty) return 0;
    final total = activities.fold<int>(0, (sum, a) => sum + a.completionPercent.clamp(0, 100));
    return total / activities.length;
  }

  Map<String, MaterialTotal> get materialTotals {
    final map = <String, MaterialTotal>{};
    for (final item in materialUsage) {
      final key = '${item.materialName}__${item.unit}'.toLowerCase();
      final existing = map[key];
      if (existing == null) {
        map[key] = MaterialTotal(name: item.materialName, unit: item.unit, quantity: item.quantityUsed);
      } else {
        map[key] = existing.copyWith(quantity: existing.quantity + item.quantityUsed);
      }
    }
    return map;
  }
}

class MaterialTotal {
  const MaterialTotal({required this.name, required this.unit, required this.quantity});
  final String name;
  final String unit;
  final double quantity;

  MaterialTotal copyWith({String? name, String? unit, double? quantity}) {
    return MaterialTotal(
      name: name ?? this.name,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
    );
  }
}

class AttendanceSummary {
  const AttendanceSummary({
    required this.present,
    required this.absent,
    required this.halfDay,
    required this.marked,
    required this.unmarked,
    required this.total,
  });
  final int present;
  final int absent;
  final int halfDay;
  final int marked;
  final int unmarked;
  final int total;
}

class ProjectAttendanceSummary {
  const ProjectAttendanceSummary({required this.projectId, required this.projectName, required this.summary, required this.attendancePercent});
  final String projectId;
  final String projectName;
  final AttendanceSummary summary;
  final double attendancePercent;
}
class DashboardMetrics {
  const DashboardMetrics({
    required this.totalActiveProjects,
    required this.overallProgressPercent,
    required this.completedToday,
    required this.pendingActivities,
    required this.delayedActivities,
    required this.recentUpdates,
  });

  final int totalActiveProjects;
  final double overallProgressPercent;
  final int completedToday;
  final int pendingActivities;
  final int delayedActivities;
  final List<DailyActivity> recentUpdates;
}

class DailyProgressReportData {
  const DailyProgressReportData({
    required this.project,
    required this.reportDate,
    required this.completedActivities,
    required this.inProgressActivities,
    required this.pendingOrDelayedActivities,
    required this.attendanceRecords,
    required this.materialUsage,
    required this.photos,
    required this.observations,
    required this.weatherObservations,
  });

  final Project project;
  final DateTime reportDate;
  final List<DailyActivity> completedActivities;
  final List<DailyActivity> inProgressActivities;
  final List<DailyActivity> pendingOrDelayedActivities;
  final List<WorkerAttendance> attendanceRecords;
  final List<MaterialUsage> materialUsage;
  final List<SitePhoto> photos;
  final List<SiteObservation> observations;
  final List<SiteObservation> weatherObservations;

  int get presentCount => attendanceRecords.where((a) => a.status == 'present').length;
  int get absentCount => attendanceRecords.where((a) => a.status == 'absent').length;
  int get halfDayCount => attendanceRecords.where((a) => a.status == 'half_day').length;
}


/// Simple app-level store (lightweight state management) for local-first data.
class AppStore extends ChangeNotifier {
  AppStore({
    ProjectRepository? projectRepository,
    ProjectRecordDao? recordDao,
    NotificationDao? notificationDao,
  })  : _projectRepository = projectRepository ?? ProjectRepositoryImpl(ProjectDao(AppDatabase.instance)),
        _recordDao = recordDao ?? ProjectRecordDao(AppDatabase.instance),
        _notificationDao = notificationDao ?? NotificationDao(AppDatabase.instance);

  static final AppStore instance = AppStore();

  final ProjectRepository _projectRepository;
  final ProjectRecordDao _recordDao;
  final NotificationDao _notificationDao;

  bool _initialized = false;
  bool _loading = false;
  String? _error;
  final List<Project> _projects = [];
  final List<DailyActivity> _activities = [];
  final List<Worker> _workers = [];
  final List<WorkerAttendance> _attendance = [];
  final List<MaterialItem> _materials = [];
  final List<MaterialUsage> _materialUsage = [];
  final List<SitePhoto> _photos = [];
  final List<SiteObservation> _observations = [];
  bool _activitiesLoading = false;
  String? _activitiesError;
  bool _workersLoading = false;
  String? _workersError;
  bool _attendanceLoading = false;
  String? _attendanceError;
  bool _materialsLoading = false;
  String? _materialsError;
  bool _materialUsageLoading = false;
  String? _materialUsageError;
  bool _photosLoading = false;
  String? _photosError;
  bool _observationsLoading = false;
  String? _observationsError;

  final List<AppNotificationItem> _notifications = [];
  Set<String> _readNotificationIds = <String>{};
  bool _notificationsLoading = false;

  bool get initialized => _initialized;
  bool get isLoading => _loading;
  String? get error => _error;
  List<Project> get projects => List.unmodifiable(_projects);
  List<DailyActivity> get activities => List.unmodifiable(_activities);
  List<Worker> get workers => List.unmodifiable(_workers);
  List<WorkerAttendance> get attendanceRecords => List.unmodifiable(_attendance);
  List<MaterialItem> get materials => List.unmodifiable(_materials);
  List<MaterialUsage> get materialUsageRecords => List.unmodifiable(_materialUsage);
  List<SitePhoto> get photos => List.unmodifiable(_photos);
  List<SiteObservation> get observations => List.unmodifiable(_observations);
  bool get activitiesLoading => _activitiesLoading;
  String? get activitiesError => _activitiesError;
  bool get workersLoading => _workersLoading;
  String? get workersError => _workersError;
  bool get attendanceLoading => _attendanceLoading;
  String? get attendanceError => _attendanceError;
  bool get materialsLoading => _materialsLoading;
  String? get materialsError => _materialsError;
  bool get materialUsageLoading => _materialUsageLoading;
  String? get materialUsageError => _materialUsageError;
  bool get photosLoading => _photosLoading;
  String? get photosError => _photosError;
  bool get observationsLoading => _observationsLoading;
  String? get observationsError => _observationsError;
  List<AppNotificationItem> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationCount => _notifications.where((n) => !n.isRead).length;
  bool get notificationsLoading => _notificationsLoading;

  Future<void> initialize() async {
    if (_initialized) return;
    await reload();
    _initialized = true;
  }

  /// Reloads all local data from SQLite. Used after backup restore/clear.
  Future<void> reload() async {
    await loadProjects();
    await loadActivities();
    await loadWorkers();
    await loadMaterials();
    await loadMaterialUsage();
    await loadPhotos();
    await loadObservations();
    await loadAllAttendance();
    await refreshNotifications();
    notifyListeners();
  }

  Future<void> loadProjects() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final items = await _projectRepository.getAllProjects();
      _projects
        ..clear()
        ..addAll(items);
    } catch (e) {
      _error = 'Failed to load projects.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> addProject(Project project) async {
    await _projectRepository.createProject(project);
    _projects.removeWhere((p) => p.id == project.id);
    _projects.insert(0, project);
    notifyListeners();
    _safeRefreshNotifications();
  }

  Future<void> updateProject(Project project) async {
    await _projectRepository.updateProject(project);
    final index = _projects.indexWhere((p) => p.id == project.id);
    if (index == -1) {
      _projects.insert(0, project);
    } else {
      _projects[index] = project;
    }
    _projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
    _safeRefreshNotifications();
  }

  Future<void> deleteProject(String id) async {
    await _projectRepository.deleteProject(id);
    _projects.removeWhere((p) => p.id == id);
    _activities.removeWhere((a) => a.projectId == id);
    // Keep worker records but detach deleted project assignment.
    for (var i = 0; i < _workers.length; i++) {
      if (_workers[i].assignedProjectId == id) {
        _workers[i] = _workers[i].copyWith(clearAssignedProjectId: true, updatedAt: DateTime.now());
      }
    }
    notifyListeners();
    _safeRefreshNotifications();
  }

  Project? getProjectById(String id) {
    for (final p in _projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  // Daily activities
  Future<void> loadActivities() async {
    _activitiesLoading = true;
    _activitiesError = null;
    notifyListeners();
    try {
      final items = await _recordDao.getAllActivities();
      _activities
        ..clear()
        ..addAll(items.map((e) => e.toEntity()));
    } catch (e) {
      _activitiesError = 'Failed to load activities.';
    } finally {
      _activitiesLoading = false;
      notifyListeners();
    }
  }

  Future<void> addActivity(DailyActivity activity) async {
    final normalized = normalizeActivity(activity);
    await _recordDao.insertActivity(DailyActivityModel.fromEntity(normalized));
    _activities.removeWhere((a) => a.id == normalized.id);
    _activities.insert(0, normalized);
    _sortActivities();
    await _recordDao.insertActivityProgressUpdate(ActivityProgressUpdateModel.fromEntity(
      ActivityProgressUpdate(
        id: _newId('apu'),
        activityId: normalized.id,
        projectId: normalized.projectId,
        previousStatus: 'not_started',
        newStatus: normalized.status,
        previousPercent: 0,
        newPercent: normalized.completionPercent,
        note: 'Activity created',
        changedAt: normalized.updatedAt,
      ),
    ));
    notifyListeners();
    _safeRefreshNotifications();
  }

  Future<void> updateActivity(DailyActivity activity) async {
    final before = getActivityById(activity.id);
    final normalized = normalizeActivity(activity);
    await _recordDao.updateActivity(DailyActivityModel.fromEntity(normalized));
    final index = _activities.indexWhere((a) => a.id == normalized.id);
    if (index == -1) {
      _activities.insert(0, normalized);
    } else {
      _activities[index] = normalized;
    }
    _sortActivities();

    if (before == null ||
        before.status != normalized.status ||
        before.completionPercent != normalized.completionPercent ||
        before.actualCompletionDate != normalized.actualCompletionDate) {
      await _recordDao.insertActivityProgressUpdate(ActivityProgressUpdateModel.fromEntity(
        ActivityProgressUpdate(
          id: _newId('apu'),
          activityId: normalized.id,
          projectId: normalized.projectId,
          previousStatus: before?.status ?? 'not_started',
          newStatus: normalized.status,
          previousPercent: before?.completionPercent ?? 0,
          newPercent: normalized.completionPercent,
          note: 'Activity details updated',
          changedAt: normalized.updatedAt,
        ),
      ));
    }
    notifyListeners();
    _safeRefreshNotifications();
  }

  Future<void> updateActivityProgress({
    required String activityId,
    required String status,
    required int completionPercent,
    DateTime? actualCompletionDate,
    String note = '',
  }) async {
    final existing = getActivityById(activityId);
    if (existing == null) return;

    final now = DateTime.now();
    final normalizedStatus = _normalizeStatus(status);
    var percent = completionPercent.clamp(0, 100);
    DateTime? actualDate = actualCompletionDate ?? existing.actualCompletionDate;

    if (normalizedStatus == 'completed') {
      percent = 100;
      actualDate = actualDate ?? DateTime(now.year, now.month, now.day);
    } else if (normalizedStatus == 'not_started') {
      percent = 0;
      actualDate = null;
    } else {
      // in_progress / delayed
      if (percent >= 100) percent = 99;
      actualDate = null;
    }

    final updated = existing.copyWith(
      status: normalizedStatus,
      completionPercent: percent,
      actualCompletionDate: actualDate,
      clearActualCompletionDate: actualDate == null,
      updatedAt: now,
    );

    await _recordDao.updateActivity(DailyActivityModel.fromEntity(updated));
    final index = _activities.indexWhere((a) => a.id == updated.id);
    if (index != -1) _activities[index] = updated;
    _sortActivities();

    await _recordDao.insertActivityProgressUpdate(ActivityProgressUpdateModel.fromEntity(
      ActivityProgressUpdate(
        id: _newId('apu'),
        activityId: updated.id,
        projectId: updated.projectId,
        previousStatus: existing.status,
        newStatus: updated.status,
        previousPercent: existing.completionPercent,
        newPercent: updated.completionPercent,
        note: note.trim().isEmpty ? 'Progress updated' : note.trim(),
        changedAt: now,
      ),
    ));

    notifyListeners();
    _safeRefreshNotifications();
  }

  Future<void> deleteActivity(String id) async {
    await _recordDao.deleteActivity(id);
    _activities.removeWhere((a) => a.id == id);
    notifyListeners();
    _safeRefreshNotifications();
  }

  DailyActivity? getActivityById(String id) {
    for (final a in _activities) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<List<ActivityProgressUpdate>> getActivityProgressHistory(String activityId) async {
    final items = await _recordDao.getActivityProgressUpdates(activityId);
    return items.map((e) => e.toEntity()).toList();
  }

  void _sortActivities() {
    _activities.sort((a, b) {
      final dateCmp = b.date.compareTo(a.date);
      if (dateCmp != 0) return dateCmp;
      return b.updatedAt.compareTo(a.updatedAt);
    });
  }

  /// Loads selected-project overview data from stored local records.
  Future<ProjectOverviewData> loadProjectOverview(String projectId) async {
    final activities = (await _recordDao.getActivities(projectId)).map((e) => e.toEntity()).toList();
    final workforce = (await _recordDao.getWorkforceEntries(projectId)).map((e) => e.toEntity()).toList();
    // Prefer in-memory usage records (includes newly recorded entries) and fall back to DB.
    final localMaterials = materialUsageForProject(projectId);
    final materials = localMaterials.isNotEmpty
        ? localMaterials
        : (await _recordDao.getMaterialUsage(projectId)).map((e) => e.toEntity()).toList();
    final localPhotos = photosForProject(projectId);
    final photos = localPhotos.isNotEmpty
        ? localPhotos
        : (await _recordDao.getSitePhotos(projectId)).map((e) => e.toEntity()).toList();
    final reports = (await _recordDao.getDailyReports(projectId)).map((e) => e.toEntity()).toList();
    final observations = observationsForProject(projectId);

    return ProjectOverviewData(
      activities: activities,
      workforceEntries: workforce,
      materialUsage: materials,
      photos: photos,
      reports: reports,
      observations: observations,
    );
  }

  // Dashboard helpers (real local data when available).
  int get totalActiveProjects =>
      _projects.where((p) => p.status == ProjectStatus.active).length;

  /// Project progress % (per project) = average completionPercent of that project's tasks.
  /// If a project has no tasks, its progress is 0%.
  double projectProgressPercent(String projectId) {
    final items = _activities.where((a) => a.projectId == projectId).toList();
    if (items.isEmpty) return 0;
    final total = items.fold<int>(0, (sum, a) => sum + a.completionPercent.clamp(0, 100));
    return total / items.length;
  }

  /// Overall dashboard progress % = average of per-project progress percentages
  /// across projects that have at least one task. If no project has tasks, 0%.
  double get overallProgressPercent {
    final projectIds = _activities.map((a) => a.projectId).toSet();
    if (projectIds.isEmpty) return 0;
    final total = projectIds.fold<double>(0, (sum, id) => sum + projectProgressPercent(id));
    return total / projectIds.length;
  }

  int get pendingActivitiesCount => _activities.where((a) => a.isPending).length;
  int get delayedActivitiesCount => _activities.where((a) => a.isDelayed).length;

  int get completedActivitiesToday {
    final now = DateTime.now();
    return _activities.where((a) {
      final d = a.actualCompletionDate;
      return a.isCompleted && d != null && d.year == now.year && d.month == now.month && d.day == now.day;
    }).length;
  }

  List<DailyActivity> get recentActivityUpdates => _activities.take(5).toList();

  // Workforce (workers master list)
  Future<void> loadWorkers() async {
    _workersLoading = true;
    _workersError = null;
    notifyListeners();
    try {
      final items = await _recordDao.getWorkers();
      _workers
        ..clear()
        ..addAll(items.map((e) => e.toEntity()));
    } catch (_) {
      _workersError = 'Failed to load workers.';
    } finally {
      _workersLoading = false;
      notifyListeners();
    }
  }

  Future<void> addWorker(Worker worker) async {
    final now = DateTime.now();
    final normalized = worker.copyWith(
      fullName: worker.fullName.trim(),
      workerId: worker.workerId.trim(),
      jobRole: worker.jobRole.trim(),
      contactNumber: worker.contactNumber.trim(),
      employmentStatus: worker.employmentStatus.trim().isEmpty ? 'active' : worker.employmentStatus.trim(),
      createdAt: worker.createdAt,
      updatedAt: now,
    );
    await _recordDao.insertWorker(WorkerModel.fromEntity(normalized));
    _workers.removeWhere((w) => w.id == normalized.id);
    _workers.insert(0, normalized);
    notifyListeners();
    _safeRefreshNotifications();
  }

  Future<void> updateWorker(Worker worker) async {
    final normalized = worker.copyWith(
      fullName: worker.fullName.trim(),
      workerId: worker.workerId.trim(),
      jobRole: worker.jobRole.trim(),
      contactNumber: worker.contactNumber.trim(),
      updatedAt: DateTime.now(),
    );
    await _recordDao.updateWorker(WorkerModel.fromEntity(normalized));
    final index = _workers.indexWhere((w) => w.id == normalized.id);
    if (index == -1) {
      _workers.insert(0, normalized);
    } else {
      _workers[index] = normalized;
    }
    _workers.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
    _safeRefreshNotifications();
  }

  Future<void> deleteWorker(String id) async {
    await _recordDao.deleteWorker(id);
    _workers.removeWhere((w) => w.id == id);
    notifyListeners();
    _safeRefreshNotifications();
  }

  Worker? getWorkerById(String id) {
    for (final w in _workers) {
      if (w.id == id) return w;
    }
    return null;
  }




  // Site observations / updates
  Future<void> loadObservations() async {
    _observationsLoading = true;
    _observationsError = null;
    notifyListeners();
    try {
      final rows = await _recordDao.getAllObservations();
      _observations
        ..clear()
        ..addAll(rows.map((e) => e.toEntity()));
    } catch (_) {
      _observationsError = 'Failed to load observations.';
    } finally {
      _observationsLoading = false;
      notifyListeners();
    }
  }

  Future<void> addObservation(SiteObservation observation) async {
    final now = DateTime.now();
    final normalized = observation.copyWith(
      title: observation.title.trim(),
      description: observation.description.trim(),
      category: observation.category.trim(),
      priority: observation.priority.trim(),
      resolutionStatus: observation.resolutionStatus.trim(),
      createdAt: observation.createdAt,
      updatedAt: now,
    );
    await _recordDao.insertObservation(SiteObservationModel.fromEntity(normalized));
    _observations.removeWhere((o) => o.id == normalized.id);
    _observations.insert(0, normalized);
    _sortObservations();
    notifyListeners();
  }

  Future<void> updateObservation(SiteObservation observation) async {
    final normalized = observation.copyWith(
      title: observation.title.trim(),
      description: observation.description.trim(),
      updatedAt: DateTime.now(),
    );
    await _recordDao.updateObservation(SiteObservationModel.fromEntity(normalized));
    final index = _observations.indexWhere((o) => o.id == normalized.id);
    if (index == -1) _observations.insert(0, normalized); else _observations[index] = normalized;
    _sortObservations();
    notifyListeners();
  }

  Future<void> deleteObservation(String id) async {
    await _recordDao.deleteObservation(id);
    _observations.removeWhere((o) => o.id == id);
    notifyListeners();
  }

  void _sortObservations() {
    _observations.sort((a, b) {
      final d = b.observedAt.compareTo(a.observedAt);
      if (d != 0) return d;
      return b.updatedAt.compareTo(a.updatedAt);
    });
  }

  List<SiteObservation> observationsForProject(String projectId) {
    final list = _observations.where((o) => o.projectId == projectId).toList()..sort((a,b)=>b.observedAt.compareTo(a.observedAt));
    return list;
  }

  List<SiteObservation> get recentObservations => _observations.take(5).toList();
  // Site photos
  Future<void> loadPhotos() async {
    _photosLoading = true;
    _photosError = null;
    notifyListeners();
    try {
      final rows = await _recordDao.getAllSitePhotos();
      _photos
        ..clear()
        ..addAll(rows.map((e) => e.toEntity()));
    } catch (_) {
      _photosError = 'Failed to load photos.';
    } finally {
      _photosLoading = false;
      notifyListeners();
    }
  }

  Future<void> addSitePhoto(SitePhoto photo) async {
    final normalized = SitePhoto(
      id: photo.id,
      projectId: photo.projectId,
      filePath: photo.filePath,
      caption: photo.caption.trim(),
      capturedAt: DateTime(photo.capturedAt.year, photo.capturedAt.month, photo.capturedAt.day),
      imageBase64: photo.imageBase64,
      createdAt: photo.createdAt ?? DateTime.now(),
    );
    await _recordDao.insertSitePhoto(SitePhotoModel.fromEntity(normalized));
    _photos.removeWhere((p) => p.id == normalized.id);
    _photos.insert(0, normalized);
    _photos.sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
    notifyListeners();
  }

  Future<void> deleteSitePhoto(String id) async {
    await _recordDao.deleteSitePhoto(id);
    _photos.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  List<SitePhoto> photosForProject(String projectId) {
    final list = _photos.where((p) => p.projectId == projectId).toList()
      ..sort((a,b){
        final c = b.capturedAt.compareTo(a.capturedAt);
        if (c != 0) return c;
        return (b.createdAt ?? b.capturedAt).compareTo(a.createdAt ?? a.capturedAt);
      });
    return list;
  }  // Materials inventory
  Future<void> loadMaterials() async {
    _materialsLoading = true;
    _materialsError = null;
    notifyListeners();
    try {
      final rows = await _recordDao.getMaterialItems();
      _materials
        ..clear()
        ..addAll(rows.map((e) => e.toEntity()));
    } catch (_) {
      _materialsError = 'Failed to load materials.';
    } finally {
      _materialsLoading = false;
      notifyListeners();
    }
  }

  Future<void> addMaterial(MaterialItem item) async {
    final now = DateTime.now();
    final normalized = item.copyWith(name: item.name.trim(), category: item.category.trim(), unit: item.unit.trim(), supplierName: item.supplierName.trim(), notes: item.notes.trim(), createdAt: item.createdAt, updatedAt: now);
    await _recordDao.insertMaterialItem(MaterialItemModel.fromEntity(normalized));
    _materials.removeWhere((m) => m.id == normalized.id);
    _materials.insert(0, normalized);
    notifyListeners();
    _safeRefreshNotifications();
  }

  Future<void> updateMaterial(MaterialItem item) async {
    final normalized = item.copyWith(name: item.name.trim(), category: item.category.trim(), unit: item.unit.trim(), supplierName: item.supplierName.trim(), notes: item.notes.trim(), updatedAt: DateTime.now());
    await _recordDao.updateMaterialItem(MaterialItemModel.fromEntity(normalized));
    final index = _materials.indexWhere((m) => m.id == normalized.id);
    if (index == -1) _materials.insert(0, normalized); else _materials[index] = normalized;
    _materials.sort((a,b)=>b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
    _safeRefreshNotifications();
  }

  Future<void> deleteMaterial(String id) async {
    await _recordDao.deleteMaterialItem(id);
    _materials.removeWhere((m) => m.id == id);
    notifyListeners();
    _safeRefreshNotifications();
  }

  MaterialItem? getMaterialById(String id) {
    for (final m in _materials) { if (m.id == id) return m; }
    return null;
  }  String? projectNameById(String? id) {
    if (id == null || id.isEmpty) return null;
    return getProjectById(id)?.name;
  }
  // Attendance
  static String dateKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> loadAttendanceForProjectDate({required String projectId, required DateTime date}) async {
    _attendanceLoading = true;
    _attendanceError = null;
    notifyListeners();
    try {
      final key = dateKey(date);
      final rows = await _recordDao.getAttendanceForProjectDate(projectId: projectId, date: key);
      _attendance.removeWhere((a) => a.projectId == projectId && a.attendanceDate == key);
      _attendance.addAll(rows.map((e) => e.toEntity()));
      _sortAttendance();
    } catch (_) {
      _attendanceError = 'Failed to load attendance.';
    } finally {
      _attendanceLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAttendanceForDate(DateTime date) async {
    _attendanceLoading = true;
    _attendanceError = null;
    notifyListeners();
    try {
      final key = dateKey(date);
      final rows = await _recordDao.getAttendanceForDate(key);
      _attendance.removeWhere((a) => a.attendanceDate == key);
      _attendance.addAll(rows.map((e) => e.toEntity()));
      _sortAttendance();
    } catch (_) {
      _attendanceError = 'Failed to load attendance.';
    } finally {
      _attendanceLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAllAttendance() async {
    _attendanceLoading = true;
    _attendanceError = null;
    notifyListeners();
    try {
      final rows = await _recordDao.getAllAttendance();
      _attendance
        ..clear()
        ..addAll(rows.map((e) => e.toEntity()));
      _sortAttendance();
    } catch (_) {
      _attendanceError = 'Failed to load attendance.';
    } finally {
      _attendanceLoading = false;
      notifyListeners();
    }
  }

  void _sortAttendance() {
    _attendance.sort((a, b) {
      final byDate = b.attendanceDate.compareTo(a.attendanceDate);
      if (byDate != 0) return byDate;
      return b.updatedAt.compareTo(a.updatedAt);
    });
  }

  List<WorkerAttendance> attendanceForWorker(String workerId) {
    final list = _attendance.where((a) => a.workerId == workerId).toList()
      ..sort((a, b) => b.attendanceDate.compareTo(a.attendanceDate));
    return list;
  }

  WorkerAttendance? attendanceFor({required String workerId, required String projectId, required DateTime date}) {
    final key = dateKey(date);
    for (final a in _attendance) {
      if (a.workerId == workerId && a.projectId == projectId && a.attendanceDate == key) return a;
    }
    return null;
  }

  Future<void> upsertAttendance({
    required String workerId,
    required String projectId,
    required DateTime date,
    required String status,
    String remarks = '',
  }) async {
    final key = dateKey(date);
    final existing = attendanceFor(workerId: workerId, projectId: projectId, date: date);
    final now = DateTime.now();
    final record = WorkerAttendance(
      id: existing?.id ?? _newId('att'),
      workerId: workerId,
      projectId: projectId,
      attendanceDate: key,
      status: status,
      remarks: remarks.trim(),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _recordDao.upsertAttendance(WorkerAttendanceModel.fromEntity(record));
    _attendance.removeWhere((a) => a.id == record.id);
    _attendance.insert(0, record);
    notifyListeners();
    _safeRefreshNotifications();
  }

  Future<void> deleteAttendanceRecord(String id) async {
    await _recordDao.deleteAttendance(id);
    _attendance.removeWhere((a) => a.id == id);
    notifyListeners();
    _safeRefreshNotifications();
  }

  // Daily progress report compilation (central feature)
  Future<DailyProgressReportData> loadDailyProgressReportData({
    required String projectId,
    required DateTime date,
  }) async {
    final project = getProjectById(projectId);
    if (project == null) throw StateError('Project not found.');
    final key = dateKey(date);
    final day = DateTime(date.year, date.month, date.day);

    // Ensure source records are available (do not duplicate; just read).
    if (_activities.isEmpty && !_activitiesLoading) await loadActivities();
    if (_attendance.isEmpty && !_attendanceLoading) await loadAllAttendance();
    if (_materialUsage.isEmpty && !_materialUsageLoading) await loadMaterialUsage();
    if (_photos.isEmpty && !_photosLoading) await loadPhotos();
    if (_observations.isEmpty && !_observationsLoading) await loadObservations();

    final activities = _activities.where((a) => a.projectId == projectId && dateKey(a.date) == key).toList();
    final completed = activities.where((a) => a.status == 'completed').toList();
    final inProgress = activities.where((a) => a.status == 'in_progress').toList();
    final pendingOrDelayed = activities.where((a) => a.status == 'not_started' || a.status == 'delayed').toList();

    final attendance = _attendance.where((a) => a.projectId == projectId && a.attendanceDate == key).toList()
      ..sort((a,b)=>b.updatedAt.compareTo(a.updatedAt));

    final materials = _materialUsage.where((u) => u.projectId == projectId && dateKey(u.date) == key).toList()
      ..sort((a,b)=>(b.createdAt ?? b.date).compareTo(a.createdAt ?? a.date));

    final photos = _photos.where((p) => p.projectId == projectId && dateKey(p.capturedAt) == key).toList()
      ..sort((a,b)=>(b.createdAt ?? b.capturedAt).compareTo(a.createdAt ?? a.capturedAt));

    final observations = _observations.where((o) => o.projectId == projectId && dateKey(o.observedAt) == key).toList()
      ..sort((a,b)=>b.observedAt.compareTo(a.observedAt));
    final weather = observations.where((o) => o.category.toLowerCase().contains('weather')).toList();

    return DailyProgressReportData(
      project: project,
      reportDate: day,
      completedActivities: completed,
      inProgressActivities: inProgress,
      pendingOrDelayedActivities: pendingOrDelayed,
      attendanceRecords: attendance,
      materialUsage: materials,
      photos: photos,
      observations: observations,
      weatherObservations: weather,
    );
  }

  Future<DailyReport?> getDailyReportForProjectDate({required String projectId, required DateTime date}) async {
    final row = await _recordDao.getDailyReportByProjectDate(projectId: projectId, reportDate: dateKey(date));
    return row?.toEntity();
  }

  Future<List<DailyReport>> getReportsForProject(String projectId) async {
    final rows = await _recordDao.getDailyReports(projectId);
    return rows.map((e) => e.toEntity()).toList();
  }

  Future<List<DailyReport>> getAllReports() async {
    final rows = await _recordDao.getAllDailyReports();
    return rows.map((e) => e.toEntity()).toList();
  }

  // Notifications / reminders (in-app, local-data driven)
  Future<void> refreshNotifications() async {
    _notificationsLoading = true;
    notifyListeners();
    try {
      _readNotificationIds = await _notificationDao.getReadIds();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final items = <AppNotificationItem>[];

      String dk(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      String fmt(DateTime d) => dk(d);

      for (final a in _activities.where((a) => !a.isCompleted && !a.isDelayed)) {
        final d = DateTime(a.date.year, a.date.month, a.date.day);
        if (d.isAfter(today)) continue;
        final id = 'pending_activity:${a.id}:${dk(d)}';
        items.add(AppNotificationItem(
          id: id,
          type: 'pending_activity',
          title: 'Pending activity',
          message: '${a.title} (${_projectName(a.projectId)}) is pending (${_activityStatusLabel(a.status)}). Scheduled: ${fmt(d)}.',
          routeKind: 'activity',
          projectId: a.projectId,
          activityId: a.id,
          severity: d.isBefore(today) ? 'warning' : 'info',
          createdAt: a.updatedAt,
          isRead: _readNotificationIds.contains(id),
        ));
      }

      for (final a in _activities.where((a) => a.isDelayed && !a.isCompleted)) {
        final d = DateTime(a.date.year, a.date.month, a.date.day);
        final id = 'delayed_activity:${a.id}:${dk(d)}';
        items.add(AppNotificationItem(
          id: id,
          type: 'delayed_activity',
          title: 'Delayed task',
          message: '${a.title} (${_projectName(a.projectId)}) is marked delayed. Scheduled: ${fmt(d)}.',
          routeKind: 'activity',
          projectId: a.projectId,
          activityId: a.id,
          severity: 'critical',
          createdAt: a.updatedAt,
          isRead: _readNotificationIds.contains(id),
        ));
      }

      for (final m in _materials.where((m) => m.isLowStock)) {
        final id = 'low_stock:${m.id}:${m.availableQuantity.toStringAsFixed(2)}:${m.minimumStockLevel.toStringAsFixed(2)}';
        items.add(AppNotificationItem(
          id: id,
          type: 'low_stock',
          title: 'Low material stock',
          message: '${m.name} is low/out of stock (${_fmtQty(m.availableQuantity)} ${m.unit} available, min ${_fmtQty(m.minimumStockLevel)} ${m.unit}).',
          routeKind: 'material',
          materialId: m.id,
          severity: m.availableQuantity <= 0 ? 'critical' : 'warning',
          createdAt: m.updatedAt,
          isRead: _readNotificationIds.contains(id),
        ));
      }

      final todayKey = dk(today);
      for (final p in _projects.where((p) => p.status == ProjectStatus.active || p.status == ProjectStatus.planned)) {
        final assigned = _workers.where((w) => w.assignedProjectId == p.id).toList();
        if (assigned.isEmpty) continue;
        final records = _attendance.where((r) => r.projectId == p.id && r.attendanceDate == todayKey).toList();
        final markedWorkerIds = records.map((r) => r.workerId).toSet();
        final missing = assigned.where((w) => !markedWorkerIds.contains(w.id)).length;
        if (missing <= 0) continue;
        final id = 'missing_attendance:${p.id}:$todayKey:$missing';
        items.add(AppNotificationItem(
          id: id,
          type: 'missing_attendance',
          title: 'Missing daily attendance',
          message: '${p.name}: attendance not marked for $missing worker${missing == 1 ? '' : 's'} today ($todayKey).',
          routeKind: 'attendance',
          projectId: p.id,
          severity: 'warning',
          createdAt: now,
          isRead: _readNotificationIds.contains(id),
        ));
      }

      final reports = await getAllReports();
      for (final p in _projects.where((p) => p.status == ProjectStatus.active || p.status == ProjectStatus.planned)) {
        final report = reports.where((r) => r.projectId == p.id && dk(r.reportDate) == todayKey).toList();
        final hasFinal = report.any((r) => _isReportFinal(r.status));
        if (hasFinal) continue;
        final hasDraft = report.any((r) => !_isReportFinal(r.status));
        final id = 'incomplete_report:${p.id}:$todayKey:${hasDraft ? 'draft' : 'missing'}';
        items.add(AppNotificationItem(
          id: id,
          type: 'incomplete_report',
          title: hasDraft ? 'Incomplete daily report (draft)' : 'Missing daily report',
          message: '${p.name}: ${hasDraft ? 'daily report is saved as draft' : 'no daily report saved'} for today ($todayKey).',
          routeKind: 'report',
          projectId: p.id,
          reportProjectId: p.id,
          reportDate: today,
          severity: hasDraft ? 'info' : 'warning',
          createdAt: now,
          isRead: _readNotificationIds.contains(id),
        ));
      }

      for (final p in _projects.where((p) => p.status != ProjectStatus.completed)) {
        final due = DateTime(p.expectedCompletionDate.year, p.expectedCompletionDate.month, p.expectedCompletionDate.day);
        final days = due.difference(today).inDays;
        String? bucket;
        String? severity;
        String? msg;
        if (days < 0) { bucket = 'overdue'; severity = 'critical'; msg = '${p.name} is overdue by ${days.abs()} day${days.abs() == 1 ? '' : 's'} (due ${fmt(due)}).'; }
        else if (days == 0) { bucket = 'today'; severity = 'critical'; msg = '${p.name} is due today (${fmt(due)}).'; }
        else if (days <= 3) { bucket = 'soon3'; severity = 'warning'; msg = '${p.name} is due in $days day${days == 1 ? '' : 's'} (${fmt(due)}).'; }
        else if (days <= 7) { bucket = 'soon7'; severity = 'info'; msg = '${p.name} is due in $days days (${fmt(due)}).'; }
        if (bucket == null) continue;
        final id = 'deadline:${p.id}:${dk(due)}:$bucket';
        items.add(AppNotificationItem(
          id: id,
          type: 'project_deadline',
          title: 'Project deadline reminder',
          message: msg!,
          routeKind: 'project',
          projectId: p.id,
          severity: severity!,
          createdAt: now,
          isRead: _readNotificationIds.contains(id),
        ));
      }

      int sev(String s) => switch (s) { 'critical' => 0, 'warning' => 1, _ => 2 };
      items.sort((a, b) {
        if (a.isRead != b.isRead) return a.isRead ? 1 : -1;
        final sc = sev(a.severity).compareTo(sev(b.severity));
        if (sc != 0) return sc;
        final ad = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bd = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bd.compareTo(ad);
      });
      _notifications
        ..clear()
        ..addAll(items);
    } finally {
      _notificationsLoading = false;
      notifyListeners();
    }
  }

  void _safeRefreshNotifications() {
    refreshNotifications().catchError((_) {});
  }

  Future<void> markNotificationRead(String id) async {
    await _notificationDao.markRead(id);
    _readNotificationIds.add(id);
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1) _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    notifyListeners();
  }

  Future<void> markAllNotificationsRead() async {
    final ids = _notifications.where((n) => !n.isRead).map((n) => n.id).toList();
    if (ids.isEmpty) return;
    await _notificationDao.markAllRead(ids);
    _readNotificationIds.addAll(ids);
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    notifyListeners();
  }

  String _projectName(String projectId) => projectNameById(projectId) ?? 'Unknown project';
  static String _activityStatusLabel(String s) => switch (s) { 'completed' => 'Completed', 'in_progress' => 'In progress', 'delayed' => 'Delayed', _ => 'Not started' };
  static String _fmtQty(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  static bool _isReportFinal(String status) {
    final s = status.trim().toLowerCase();
    return s == 'final' || s == 'finalized';
  }

  Future<DailyReport> saveDailyProgressReport({
    DailyReport? existing,
    required String projectId,
    required DateTime date,
    required String weatherCondition,
    required String summary,
    required String supervisorRemarks,
    required String additionalUpdates,
    required String status,
  }) async {
    final now = DateTime.now();
    final day = DateTime(date.year, date.month, date.day);
    final report = DailyReport(
      id: existing?.id ?? _newId('rpt'),
      projectId: projectId,
      reportDate: day,
      weatherCondition: weatherCondition.trim(),
      summary: summary.trim(),
      supervisorRemarks: supervisorRemarks.trim(),
      additionalUpdates: additionalUpdates.trim(),
      status: status.trim().isEmpty ? 'draft' : status.trim(),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    final model = DailyReportModel.fromEntity(report);
    if (existing == null) {
      await _recordDao.insertDailyReport(model);
    } else {
      await _recordDao.updateDailyReport(model);
    }
    notifyListeners();
    _safeRefreshNotifications();
    return report;
  }

  String buildDailyProgressSummary(DailyProgressReportData data, {String manualSummary = ''}) {
    final workers = _workers.where((w) => w.assignedProjectId == data.project.id).toList();
    final a = attendanceSummaryForProjectDate(projectId: data.project.id, date: data.reportDate, workers: workers);
    final lines = <String>[
      'Project: ${data.project.name}',
      'Date: ${dateKey(data.reportDate)}',
      'Completed activities: ${data.completedActivities.length}',
      'In-progress activities: ${data.inProgressActivities.length}',
      'Pending/delayed tasks: ${data.pendingOrDelayedActivities.length}',
      'Attendance (P/A/H): ${a.present}/${a.absent}/${a.halfDay} (marked ${a.marked}/${a.total})',
      'Material consumption entries: ${data.materialUsage.length}',
      'Site photos: ${data.photos.length}',
      'Site observations: ${data.observations.length}',
    ];
    if (data.weatherObservations.isNotEmpty) {
      lines.add('Weather observations: ${data.weatherObservations.length}');
    }
    if (manualSummary.trim().isNotEmpty) {
      lines.add('Summary: ${manualSummary.trim()}');
    }
    return lines.join('\n');
  }


  AttendanceSummary attendanceSummaryForProjectDate({required String projectId, required DateTime date, required List<Worker> workers}) {
    final key = dateKey(date);
    final records = _attendance.where((a) => a.projectId == projectId && a.attendanceDate == key).toList();
    final byWorker = {for (final r in records) r.workerId: r};
    var present = 0;
    var absent = 0;
    var halfDay = 0;
    for (final w in workers) {
      final r = byWorker[w.id];
      if (r == null) continue;
      if (r.status == 'present') present++;
      if (r.status == 'absent') absent++;
      if (r.status == 'half_day') halfDay++;
    }
    final marked = present + absent + halfDay;
    final unmarked = (workers.length - marked).clamp(0, workers.length);
    return AttendanceSummary(present: present, absent: absent, halfDay: halfDay, marked: marked, unmarked: unmarked, total: workers.length);
  }

  AttendanceSummary dailyAttendanceSummary(DateTime date, {List<Worker>? workers}) {
    final key = dateKey(date);
    final sourceWorkers = workers ?? _workers;
    final records = _attendance.where((a) => a.attendanceDate == key).toList();
    // Count by unique worker for the day (latest record wins if duplicates ever exist from older data).
    final byWorker = <String, WorkerAttendance>{};
    for (final r in records) {
      final existing = byWorker[r.workerId];
      if (existing == null || r.updatedAt.isAfter(existing.updatedAt)) byWorker[r.workerId] = r;
    }
    var present = 0; var absent = 0; var halfDay = 0;
    for (final r in byWorker.values) {
      if (r.status == 'present') present++;
      if (r.status == 'absent') absent++;
      if (r.status == 'half_day') halfDay++;
    }
    final marked = present + absent + halfDay;
    final total = sourceWorkers.length;
    final unmarked = (total - marked).clamp(0, total);
    return AttendanceSummary(present: present, absent: absent, halfDay: halfDay, marked: marked, unmarked: unmarked, total: total);
  }

  double attendancePercentage(AttendanceSummary summary) {
    if (summary.total == 0) return 0;
    // Half-day counts as 0.5 presence.
    final attended = summary.present + (summary.halfDay * 0.5);
    return (attended / summary.total) * 100;
  }


  // Material consumption / usage history
  Future<void> loadMaterialUsage() async {
    _materialUsageLoading = true;
    _materialUsageError = null;
    notifyListeners();
    try {
      final rows = await _recordDao.getAllMaterialUsage();
      _materialUsage
        ..clear()
        ..addAll(rows.map((e) => e.toEntity()));
    } catch (_) {
      _materialUsageError = 'Failed to load material usage.';
    } finally {
      _materialUsageLoading = false;
      notifyListeners();
    }
  }

  Future<void> recordMaterialUsage({
    required String projectId,
    required String materialId,
    required double quantityUsed,
    required DateTime date,
    String description = '',
  }) async {
    if (quantityUsed <= 0) {
      throw ArgumentError('Quantity must be greater than zero.');
    }
    final material = getMaterialById(materialId);
    if (material == null) throw StateError('Material not found.');
    if (quantityUsed > material.availableQuantity) {
      throw StateError('Insufficient stock. Available: ${material.availableQuantity} ${material.unit}.');
    }

    final now = DateTime.now();
    final usage = MaterialUsage(
      id: _newId('mu'),
      projectId: projectId,
      materialId: materialId,
      date: DateTime(date.year, date.month, date.day),
      materialName: material.name,
      quantityUsed: quantityUsed,
      unit: material.unit,
      description: description.trim(),
      createdAt: now,
    );

    // Persist usage record first, then decrement inventory.
    await _recordDao.insertMaterialUsage(MaterialUsageModel(
      id: usage.id,
      projectId: usage.projectId,
      materialId: usage.materialId,
      date: dateKey(usage.date),
      materialName: usage.materialName,
      quantityUsed: usage.quantityUsed,
      unit: usage.unit,
      description: usage.description,
      createdAt: usage.createdAt?.toIso8601String(),
    ));

    final updatedMaterial = material.copyWith(
      availableQuantity: (material.availableQuantity - quantityUsed).clamp(0, double.infinity),
      updatedAt: now,
    );
    await _recordDao.updateMaterialItem(MaterialItemModel.fromEntity(updatedMaterial));

    _materialUsage.insert(0, usage);
    final idx = _materials.indexWhere((m) => m.id == updatedMaterial.id);
    if (idx != -1) _materials[idx] = updatedMaterial;
    notifyListeners();
  }

  List<MaterialUsage> materialUsageForProject(String projectId) {
    final list = _materialUsage.where((u) => u.projectId == projectId).toList()
      ..sort((a,b){
        final d = b.date.compareTo(a.date);
        if (d != 0) return d;
        return (b.createdAt ?? b.date).compareTo(a.createdAt ?? a.date);
      });
    return list;
  }  List<ProjectAttendanceSummary> projectAttendanceSummariesForDate(DateTime date) {
    final key = dateKey(date);
    final result = <ProjectAttendanceSummary>[];
    for (final project in _projects) {
      final workers = _workers.where((w) => w.assignedProjectId == project.id).toList();
      final records = _attendance.where((a) => a.projectId == project.id && a.attendanceDate == key).toList();
      final byWorker = <String, WorkerAttendance>{};
      for (final r in records) {
        final existing = byWorker[r.workerId];
        if (existing == null || r.updatedAt.isAfter(existing.updatedAt)) byWorker[r.workerId] = r;
      }
      var present = 0; var absent = 0; var halfDay = 0;
      for (final w in workers) {
        final r = byWorker[w.id];
        if (r == null) continue;
        if (r.status == 'present') present++;
        if (r.status == 'absent') absent++;
        if (r.status == 'half_day') halfDay++;
      }
      final marked = present + absent + halfDay;
      final total = workers.length;
      final unmarked = (total - marked).clamp(0, total);
      final summary = AttendanceSummary(present: present, absent: absent, halfDay: halfDay, marked: marked, unmarked: unmarked, total: total);
      result.add(ProjectAttendanceSummary(projectId: project.id, projectName: project.name, summary: summary, attendancePercent: attendancePercentage(summary)));
    }
    result.sort((a, b) => b.summary.marked.compareTo(a.summary.marked));
    return result;
  }
  DashboardMetrics get dashboardMetrics => DashboardMetrics(
        totalActiveProjects: totalActiveProjects,
        overallProgressPercent: overallProgressPercent,
        completedToday: completedActivitiesToday,
        pendingActivities: pendingActivitiesCount,
        delayedActivities: delayedActivitiesCount,
        recentUpdates: recentActivityUpdates,
      );

  List<Project> get recentProjects => _projects.take(5).toList();

  static DailyActivity normalizeActivity(DailyActivity activity) {
    final status = _normalizeStatus(activity.status);
    var percent = activity.completionPercent.clamp(0, 100);
    DateTime? actual = activity.actualCompletionDate;
    if (status == 'completed') {
      percent = 100;
      actual ??= activity.updatedAt;
      actual = DateTime(actual.year, actual.month, actual.day);
    } else if (status == 'not_started') {
      percent = 0;
      actual = null;
    } else {
      if (percent >= 100) percent = 99;
      actual = null;
    }
    return activity.copyWith(
      status: status,
      completionPercent: percent,
      actualCompletionDate: actual,
      clearActualCompletionDate: actual == null,
    );
  }

  static String _normalizeStatus(String value) {
    switch (value) {
      case 'planned':
        return 'not_started';
      case 'blocked':
        return 'delayed';
      case 'not_started':
      case 'in_progress':
      case 'completed':
      case 'delayed':
        return value;
      default:
        return 'not_started';
    }
  }

  static String _newId(String prefix) => '${prefix}_${DateTime.now().microsecondsSinceEpoch}';
}