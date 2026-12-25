import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../data/local/backup/backup_service.dart';
import '../../../data/local/db/app_database.dart';
import '../../../state/app_settings_controller.dart';
import '../../../state/app_store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _settings = AppSettingsController.instance;
  final _store = AppStore.instance;
  late final BackupService _backupService;
  bool _busy = false;
  Map<String, int> _counts = const {};
  List<BackupFileInfo> _backupFiles = const [];
  String? _status;

  @override
  void initState() {
    super.initState();
    _backupService = BackupService(AppDatabase.instance);
    _refreshLocalDataInfo();
  }

  Future<void> _refreshLocalDataInfo() async {
    try {
      final counts = await _backupService.tableCounts();
      final files = await _backupService.listBackups(limit: 10);
      if (!mounted) return;
      setState(() {
        _counts = counts;
        _backupFiles = files;
      });
    } catch (_) {
      // Ignore info refresh errors; actions will show explicit errors.
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_settings, _store]),
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        return ListView(
          children: [
            const AppSectionHeader(
              title: 'Settings',
              subtitle: 'Manage appearance, preferences, and local data. Backups are stored on this device.',
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_status != null) ...[
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: scheme.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(_status!)),
                    IconButton(onPressed: () => setState(() => _status = null), icon: const Icon(Icons.close)),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            _sectionTitle(context, 'Appearance'),
            AppCard(
              child: Column(children: [
                ListTile(
                  leading: Icon(Icons.palette_outlined, color: scheme.primary),
                  title: const Text('Theme'),
                  subtitle: Text(_themeModeLabel(_settings.themeMode)),
                ),
                RadioListTile<ThemeMode>(
                  value: ThemeMode.system,
                  groupValue: _settings.themeMode,
                  onChanged: _busy ? null : (v) { if (v != null) _settings.setThemeMode(v); },
                  title: const Text('System default'),
                  secondary: const Icon(Icons.brightness_auto),
                ),
                RadioListTile<ThemeMode>(
                  value: ThemeMode.light,
                  groupValue: _settings.themeMode,
                  onChanged: _busy ? null : (v) { if (v != null) _settings.setThemeMode(v); },
                  title: const Text('Light'),
                  secondary: const Icon(Icons.light_mode),
                ),
                RadioListTile<ThemeMode>(
                  value: ThemeMode.dark,
                  groupValue: _settings.themeMode,
                  onChanged: _busy ? null : (v) { if (v != null) _settings.setThemeMode(v); },
                  title: const Text('Dark'),
                  secondary: const Icon(Icons.dark_mode),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),

            _sectionTitle(context, 'Application preferences'),
            AppCard(
              child: Column(children: [
                SwitchListTile(
                  secondary: Icon(Icons.view_sidebar_outlined, color: scheme.primary),
                  title: const Text('Compact navigation labels'),
                  subtitle: const Text('Use a tighter layout preference for navigation areas where supported.'),
                  value: _settings.compactNavigation,
                  onChanged: _busy ? null : (v) => _settings.setCompactNavigation(v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(Icons.verified_user_outlined, color: scheme.primary),
                  title: const Text('Confirm before restore'),
                  subtitle: const Text('Show a confirmation step before replacing local data from a backup.'),
                  value: _settings.confirmBeforeRestore,
                  onChanged: _busy ? null : (v) => _settings.setConfirmBeforeRestore(v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(Icons.badge_outlined, color: scheme.primary),
                  title: const Text('Show worker/project IDs in lists'),
                  subtitle: const Text('Display internal IDs for easier identification. Sensitive contact details are not shown here.'),
                  value: _settings.showProjectCodes,
                  onChanged: _busy ? null : (v) => _settings.setShowProjectCodes(v),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),

            _sectionTitle(context, 'Date format'),
            AppCard(
              child: Column(children: [
                ListTile(
                  leading: Icon(Icons.event_outlined, color: scheme.primary),
                  title: const Text('Preferred date format'),
                  subtitle: Text('Preview: ${_settings.formatDate(DateTime.now())}'),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
                  child: DropdownButtonFormField<AppDateFormatPreference>(
                    value: _settings.dateFormat,
                    decoration: const InputDecoration(labelText: 'Date format'),
                    items: AppDateFormatPreference.values
                        .map((f) => DropdownMenuItem(value: f, child: Text('${f.label} (${_settingsPreview(f)})')))
                        .toList(),
                    onChanged: _busy ? null : (v) { if (v != null) _settings.setDateFormat(v); },
                  ),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),

            _sectionTitle(context, 'Local data management'),
            AppCard(
              child: Column(children: [
                ListTile(
                  leading: Icon(Icons.storage_outlined, color: scheme.primary),
                  title: const Text('Local data on this device'),
                  subtitle: Text(_countsSummary()),
                  trailing: IconButton(tooltip: 'Refresh', onPressed: _busy ? null : _refreshLocalDataInfo, icon: const Icon(Icons.refresh)),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.folder_outlined, color: scheme.primary),
                  title: const Text('Backup storage location'),
                  subtitle: const Text('App documents folder (local). Backup files contain project/worker records; keep them private.'),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(onPressed: _busy ? null : _exportData, icon: const Icon(Icons.ios_share_outlined), label: const Text('Export data (JSON)')),
                    OutlinedButton.icon(onPressed: _busy ? null : _clearLocalData, icon: const Icon(Icons.delete_outline), label: const Text('Clear local data')),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),

            _sectionTitle(context, 'Backup and restore'),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ListTile(
                  leading: Icon(Icons.backup_outlined, color: scheme.primary),
                  title: const Text('Backup & restore'),
                  subtitle: const Text('Backups are validated before restore. A safety backup is created before restore/clear operations.'),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.sm),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(onPressed: _busy ? null : _createBackup, icon: const Icon(Icons.save_outlined), label: const Text('Create backup')),
                    OutlinedButton.icon(onPressed: _busy ? null : _refreshLocalDataInfo, icon: const Icon(Icons.refresh), label: const Text('Refresh backups')),
                  ]),
                ),
                if (_backupFiles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
                    child: Text('No backup files found yet.'),
                  )
                else ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.xs),
                    child: Text('Available backups (latest first)'),
                  ),
                  ..._backupFiles.map((f) => _backupTile(context, f)),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ]),
            ),
            const SizedBox(height: AppSpacing.md),

            _sectionTitle(context, 'About'),
            AppCard(
              child: Column(children: [
                ListTile(
                  leading: Icon(Icons.info_outline, color: scheme.primary),
                  title: const Text('About SiteSupervisor'),
                  subtitle: const Text('Construction site daily progress reporting. Local-first app for project, activity, workforce, materials, photos, observations, and report management.'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.verified_outlined),
                  title: Text('Application version'),
                  subtitle: Text('1.0.0+1'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.privacy_tip_outlined),
                  title: Text('Data & privacy'),
                  subtitle: Text('Records are stored locally on this device. Exports/backups may contain project and worker records; store and share them only when necessary.'),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        );
      },
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  Widget _backupTile(BuildContext context, BackupFileInfo file) {
    final modified = file.modified;
    final subtitle = modified == null
        ? 'Local backup file'
        : 'Modified: ${_settings.formatDateTime(modified)}';
    return ListTile(
      leading: const Icon(Icons.description_outlined),
      title: Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle),
      trailing: Wrap(spacing: 4, children: [
        TextButton(onPressed: _busy ? null : () => _inspectBackup(file.path), child: const Text('Check')),
        FilledButton.tonal(onPressed: _busy ? null : () => _restoreBackup(file.path), child: const Text('Restore')),
      ]),
    );
  }

  String _countsSummary() {
    if (_counts.isEmpty) return 'No data summary loaded yet.';
    int v(String k) => _counts[k] ?? 0;
    final total = _counts.values.fold<int>(0, (a, b) => a + b);
    return 'Projects: ${v('projects')}, Activities: ${v('daily_activities')}, Workers: ${v('workers')}, Attendance: ${v('worker_attendance')}, Materials: ${v('materials_inventory')}, Reports: ${v('daily_reports')} (total records: $total).';
  }

  static String _themeModeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System default';
    }
  }

  String _settingsPreview(AppDateFormatPreference f) {
    // Preview only (no persistence): compute manually.
    switch (f) {
      case AppDateFormatPreference.ymd:
        return '2026-04-09';
      case AppDateFormatPreference.dmy:
        return '09/04/2026';
      case AppDateFormatPreference.mdy:
        return '04/09/2026';
      case AppDateFormatPreference.dMonY:
        return '09 Apr 2026';
    }
  }

  Future<void> _createBackup() async {
    setState(() { _busy = true; _status = null; });
    try {
      final file = await _backupService.exportBackup();
      await _refreshLocalDataInfo();
      if (!mounted) return;
      setState(() => _status = 'Backup created: ${file.name}');
    } catch (e) {
      _showError(_friendlyError(e, 'Could not create backup.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportData() async {
    setState(() { _busy = true; _status = null; });
    try {
      final file = await _backupService.exportBackup(prefix: 'sitesupervisor_export');
      await _refreshLocalDataInfo();
      if (!mounted) return;
      setState(() => _status = 'Data exported (JSON): ${file.name}. Keep this file private.');
    } catch (e) {
      _showError(_friendlyError(e, 'Could not export data.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _inspectBackup(String path) async {
    setState(() { _busy = true; });
    try {
      final counts = await _backupService.inspectBackupFile(path);
      final total = counts.values.fold<int>(0, (a, b) => a + b);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Backup check'),
          content: Text('Backup is valid.\n\nRecords: $total\nProjects: ${counts['projects'] ?? 0}\nWorkers: ${counts['workers'] ?? 0}\nActivities: ${counts['daily_activities'] ?? 0}\nReports: ${counts['daily_reports'] ?? 0}\n\nNo data was changed.'),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
        ),
      );
    } catch (e) {
      _showError(_friendlyError(e, 'Backup validation failed.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup(String path) async {
    if (_settings.confirmBeforeRestore) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Restore backup?'),
          content: const Text(
            'This will replace current local records with the selected backup after validation.\n\nA safety backup of your current local data will be created first. Continue?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Restore')),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() { _busy = true; _status = null; });
    try {
      await _backupService.restoreFromFile(path, createPreRestoreBackup: true);
      await _store.reload();
      await _refreshLocalDataInfo();
      if (!mounted) return;
      setState(() => _status = 'Backup restored successfully. A safety backup of previous local data was saved.');
    } catch (e) {
      _showError(_friendlyError(e, 'Could not restore backup.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear local data?'),
        content: const Text('This will remove local projects, workers, activities, attendance, materials, photos, observations, reports, and notification read state from this device.\n\nA safety backup will be created first.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clear data')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() { _busy = true; _status = null; });
    try {
      await _backupService.clearAllLocalData(createBackupFirst: true);
      await _store.reload();
      await _refreshLocalDataInfo();
      if (!mounted) return;
      setState(() => _status = 'Local data cleared. A safety backup was saved before clearing.');
    } catch (e) {
      _showError(_friendlyError(e, 'Could not clear local data.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _friendlyError(Object e, String fallback) {
    if (e is BackupException) return e.message;
    return fallback;
  }
}