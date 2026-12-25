import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const _dbName = 'sitesupervisor.db';
  static const _dbVersion = 12;

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;
    _database = await _open();
    return _database!;
  }

  Future<Database> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, _dbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createProjectTables(db);
    await _createProjectRecordTables(db);
    await _createWorkerTables(db);
    await _createAttendanceTables(db);
    await _createMaterialInventoryTables(db);
    await _createObservationTables(db);
    await _createNotificationTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createProjectRecordTables(db);
    }
    if (oldVersion < 3) {
      await _migrateDailyActivitiesToV3(db);
    }
    if (oldVersion < 4) {
      await _migrateDailyActivitiesToV4(db);
    }
    if (oldVersion < 5) {
      await _createWorkerTables(db);
    }
    if (oldVersion < 6) {
      await _createAttendanceTables(db);
    }
    if (oldVersion < 7) {
      await _createMaterialInventoryTables(db);
    }
    if (oldVersion < 8) {
      await _migrateMaterialUsageToV8(db);
    }
    if (oldVersion < 9) {
      await _migrateSitePhotosToV9(db);
    }
    if (oldVersion < 10) {
      await _createObservationTables(db);
    }
    if (oldVersion < 11) {
      await _ensureDailyReportColumns(db);
    }
    if (oldVersion < 12) {
      await _createNotificationTables(db);
    }
  }

  Future<void> _createProjectTables(Database db) async {
    await db.execute('''
      CREATE TABLE projects (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        location TEXT NOT NULL,
        client_name TEXT NOT NULL,
        site_supervisor TEXT NOT NULL,
        start_date TEXT NOT NULL,
        expected_completion_date TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_projects_status ON projects(status)');
    await db.execute('CREATE INDEX idx_projects_name ON projects(name)');
  }

  Future<void> _createProjectRecordTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_activities (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        activity_date TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        assigned_person TEXT NOT NULL DEFAULT '',
        priority TEXT NOT NULL DEFAULT 'medium',
        status TEXT NOT NULL DEFAULT 'not_started',
        completion_percent INTEGER NOT NULL DEFAULT 0,
        actual_completion_date TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_activities_project ON daily_activities(project_id, activity_date DESC)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_activities_date ON daily_activities(activity_date DESC)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_activities_status ON daily_activities(status)');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS activity_progress_updates (
        id TEXT PRIMARY KEY,
        activity_id TEXT NOT NULL,
        project_id TEXT NOT NULL,
        previous_status TEXT NOT NULL,
        new_status TEXT NOT NULL,
        previous_percent INTEGER NOT NULL DEFAULT 0,
        new_percent INTEGER NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT '',
        changed_at TEXT NOT NULL,
        FOREIGN KEY(activity_id) REFERENCES daily_activities(id) ON DELETE CASCADE,
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_progress_activity ON activity_progress_updates(activity_id, changed_at DESC)');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS workforce_entries (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        entry_date TEXT NOT NULL,
        role TEXT NOT NULL,
        present_count INTEGER NOT NULL DEFAULT 0,
        absent_count INTEGER NOT NULL DEFAULT 0,
        created_at TEXT,
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_workforce_project ON workforce_entries(project_id, entry_date DESC)');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS material_usage (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        material_id TEXT,
        usage_date TEXT NOT NULL,
        material_name TEXT NOT NULL,
        quantity_used REAL NOT NULL DEFAULT 0,
        unit TEXT NOT NULL DEFAULT '',
        description TEXT NOT NULL DEFAULT '',
        created_at TEXT,
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_materials_project ON material_usage(project_id, usage_date DESC)');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS site_photos (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        file_path TEXT NOT NULL DEFAULT '',
        caption TEXT NOT NULL DEFAULT '',
        captured_at TEXT NOT NULL,
        image_base64 TEXT,
        created_at TEXT,
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_photos_project ON site_photos(project_id, captured_at DESC)');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_reports (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        report_date TEXT NOT NULL,
        weather_condition TEXT NOT NULL DEFAULT '',
        summary TEXT NOT NULL DEFAULT '',
        supervisor_remarks TEXT NOT NULL DEFAULT '',
        additional_updates TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'draft',
        created_at TEXT,
        updated_at TEXT,
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_reports_project ON daily_reports(project_id, report_date DESC)');
  }

  Future<void> _createWorkerTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS workers (
        id TEXT PRIMARY KEY,
        worker_code TEXT NOT NULL,
        full_name TEXT NOT NULL,
        job_role TEXT NOT NULL,
        contact_number TEXT NOT NULL,
        assigned_project_id TEXT,
        employment_status TEXT NOT NULL DEFAULT 'active',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY(assigned_project_id) REFERENCES projects(id) ON DELETE SET NULL
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_workers_role ON workers(job_role)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_workers_name ON workers(full_name)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_workers_code ON workers(worker_code)');
  }


  Future<void> _createAttendanceTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS worker_attendance (
        id TEXT PRIMARY KEY,
        worker_id TEXT NOT NULL,
        project_id TEXT NOT NULL,
        attendance_date TEXT NOT NULL,
        status TEXT NOT NULL,
        remarks TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY(worker_id) REFERENCES workers(id) ON DELETE CASCADE,
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE,
        UNIQUE(worker_id, project_id, attendance_date)
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_date_project ON worker_attendance(project_id, attendance_date)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_worker ON worker_attendance(worker_id, attendance_date DESC)');
  }
  Future<void> _migrateDailyActivitiesToV3(Database db) async {
    final columns = await db.rawQuery("PRAGMA table_info(daily_activities)");
    final names = columns.map((c) => (c['name'] as String).toLowerCase()).toSet();

    Future<void> addColumn(String name, String ddl) async {
      if (!names.contains(name.toLowerCase())) {
        await db.execute('ALTER TABLE daily_activities ADD COLUMN $ddl');
      }
    }

    await addColumn('description', "description TEXT NOT NULL DEFAULT ''");
    await addColumn('assigned_person', "assigned_person TEXT NOT NULL DEFAULT ''");
    await addColumn('priority', "priority TEXT NOT NULL DEFAULT 'medium'");
    await addColumn('updated_at', "updated_at TEXT");

    final now = DateTime.now().toIso8601String();
    await db.execute(
      "UPDATE daily_activities SET created_at = ? WHERE created_at IS NULL OR created_at = ''",
      [now],
    );
    await db.execute(
      "UPDATE daily_activities SET updated_at = ? WHERE updated_at IS NULL OR updated_at = ''",
      [now],
    );
  }

  Future<void> _migrateDailyActivitiesToV4(Database db) async {
    final columns = await db.rawQuery("PRAGMA table_info(daily_activities)");
    final names = columns.map((c) => (c['name'] as String).toLowerCase()).toSet();

    Future<void> addColumn(String name, String ddl) async {
      if (!names.contains(name.toLowerCase())) {
        await db.execute('ALTER TABLE daily_activities ADD COLUMN $ddl');
      }
    }

    await addColumn('completion_percent', 'completion_percent INTEGER NOT NULL DEFAULT 0');
    await addColumn('actual_completion_date', 'actual_completion_date TEXT');

    await db.execute("UPDATE daily_activities SET status = 'not_started' WHERE status = 'planned'");
    await db.execute("UPDATE daily_activities SET status = 'delayed' WHERE status = 'blocked'");
    await db.execute("UPDATE daily_activities SET completion_percent = 100 WHERE status = 'completed' AND (completion_percent IS NULL OR completion_percent = 0)");
    await db.execute("UPDATE daily_activities SET completion_percent = 0 WHERE completion_percent IS NULL");
    await db.execute("UPDATE daily_activities SET actual_completion_date = activity_date WHERE status = 'completed' AND (actual_completion_date IS NULL OR actual_completion_date = '')");

    await db.execute('''
      CREATE TABLE IF NOT EXISTS activity_progress_updates (
        id TEXT PRIMARY KEY,
        activity_id TEXT NOT NULL,
        project_id TEXT NOT NULL,
        previous_status TEXT NOT NULL,
        new_status TEXT NOT NULL,
        previous_percent INTEGER NOT NULL DEFAULT 0,
        new_percent INTEGER NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT '',
        changed_at TEXT NOT NULL,
        FOREIGN KEY(activity_id) REFERENCES daily_activities(id) ON DELETE CASCADE,
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_progress_activity ON activity_progress_updates(activity_id, changed_at DESC)');
  }

  Future<void> _createMaterialInventoryTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS material_items (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'General',
        unit TEXT NOT NULL DEFAULT '',
        available_quantity REAL NOT NULL DEFAULT 0,
        minimum_stock_level REAL NOT NULL DEFAULT 0,
        supplier_name TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_material_items_name ON material_items(name)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_material_items_category ON material_items(category)');
  }

  Future<void> _migrateMaterialUsageToV8(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(material_usage)');
    final names = columns.map((c) => (c['name'] as String).toLowerCase()).toSet();

    Future<void> addColumn(String name, String ddl) async {
      if (!names.contains(name.toLowerCase())) {
        await db.execute('ALTER TABLE material_usage ADD COLUMN $ddl');
      }
    }

    await addColumn('material_id', 'material_id TEXT');
    await addColumn('unit', "unit TEXT NOT NULL DEFAULT ''");
    await addColumn('description', "description TEXT NOT NULL DEFAULT ''");
    await db.execute('CREATE INDEX IF NOT EXISTS idx_material_usage_material ON material_usage(material_id)');
  }

  Future<void> _migrateSitePhotosToV9(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(site_photos)');
    final names = columns.map((c) => (c['name'] as String).toLowerCase()).toSet();
    if (!names.contains('image_base64')) {
      await db.execute('ALTER TABLE site_photos ADD COLUMN image_base64 TEXT');
    }
  }

  Future<void> _createObservationTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS site_observations (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        observed_at TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'General remark',
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        priority TEXT NOT NULL DEFAULT 'medium',
        resolution_status TEXT NOT NULL DEFAULT 'open',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_observations_project ON site_observations(project_id, observed_at DESC)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_observations_status ON site_observations(resolution_status)');
  }

  Future<void> _ensureDailyReportColumns(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(daily_reports)');
    final names = columns.map((c) => (c['name'] as String).toLowerCase()).toSet();

    Future<void> addColumn(String name, String ddl) async {
      if (!names.contains(name.toLowerCase())) {
        await db.execute('ALTER TABLE daily_reports ADD COLUMN $ddl');
      }
    }

    await addColumn('weather_condition', "weather_condition TEXT NOT NULL DEFAULT ''");
    await addColumn('summary', "summary TEXT NOT NULL DEFAULT ''");
    await addColumn('supervisor_remarks', "supervisor_remarks TEXT NOT NULL DEFAULT ''");
    await addColumn('additional_updates', "additional_updates TEXT NOT NULL DEFAULT ''");
    await addColumn('status', "status TEXT NOT NULL DEFAULT 'draft'");
    await addColumn('created_at', 'created_at TEXT');
    await addColumn('updated_at', 'updated_at TEXT');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_reports_date ON daily_reports(report_date DESC)');
  }

  Future<void> _createNotificationTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notification_reads (
        notification_id TEXT PRIMARY KEY,
        read_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    await db?.close();
  }
}