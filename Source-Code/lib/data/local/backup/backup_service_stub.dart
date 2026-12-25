import '../db/app_database.dart';
import 'backup_service_models.dart';

class BackupService {
  BackupService(this._appDatabase);
  // ignore: unused_field
  final AppDatabase _appDatabase;

  Future<List<BackupFileInfo>> listBackups({int limit = 10}) async => const [];

  Future<BackupFileInfo> exportBackup({String? prefix}) async {
    throw BackupException('Local file backups are supported on mobile/desktop only.');
  }

  Future<BackupFileInfo> exportBackupToPath(String targetPath) async {
    throw BackupException('Local file backups are supported on mobile/desktop only.');
  }

  Future<Map<String, int>> inspectBackupFile(String path) async {
    throw BackupException('Local file backups are supported on mobile/desktop only.');
  }

  Future<void> restoreFromFile(
    String path, {
    bool createPreRestoreBackup = true,
  }) async {
    throw BackupException('Local file backups are supported on mobile/desktop only.');
  }

  Future<int> countLocalRecords() async => 0;

  Future<Map<String, int>> tableCounts() async => const {};

  Future<void> clearAllLocalData({bool createBackupFirst = true}) async {
    throw BackupException('Local data clearing is supported on mobile/desktop only.');
  }
}
