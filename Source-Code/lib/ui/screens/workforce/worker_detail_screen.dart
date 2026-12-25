import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/worker.dart';
import '../../../domain/entities/worker_attendance.dart';
import '../../../state/app_store.dart';
import 'worker_form_screen.dart';

class WorkerDetailScreen extends StatefulWidget {
  const WorkerDetailScreen({super.key, required this.workerId});

  final String workerId;

  @override
  State<WorkerDetailScreen> createState() => _WorkerDetailScreenState();
}

class _WorkerDetailScreenState extends State<WorkerDetailScreen> {
  final AppStore _store = AppStore.instance;
  bool _loadingHistory = false;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onChanged);
    _load();
  }

  void _onChanged() { if (mounted) setState(() {}); }

  Future<void> _load() async {
    setState(() => _loadingHistory = true);
    await _store.loadAllAttendance();
    if (mounted) setState(() => _loadingHistory = false);
  }

  @override
  void dispose() {
    _store.removeListener(_onChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final worker = _store.getWorkerById(widget.workerId);
    return Scaffold(
      appBar: AppBar(
        title: Text(worker?.fullName ?? 'Worker profile'),
        actions: [
          if (worker != null)
            IconButton(
              tooltip: 'Edit worker',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => WorkerFormScreen(worker: worker))),
            ),
          if (worker != null)
            IconButton(
              tooltip: 'Delete worker',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, worker),
            ),
        ],
      ),
      body: worker == null
          ? const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: AppEmptyState(icon: Icons.person_off_outlined, title: 'Worker not found', message: 'This worker record may have been deleted.'),
            )
          : ListView(
              padding: ResponsiveLayout.pagePadding(context),
              children: [
                _header(context, _store, worker),
                const SizedBox(height: AppSpacing.lg),
                _detailsCard(context, _store, worker),
                const SizedBox(height: AppSpacing.lg),
                _attendanceHistoryCard(context, worker),
              ],
            ),
    );
  }

  Widget _header(BuildContext context, AppStore store, Worker worker) {
    final theme = Theme.of(context);
    final statusColor = switch (worker.employmentStatus) {
      'active' => AppColors.success,
      'on_leave' => AppColors.warning,
      _ => theme.colorScheme.outline,
    };
    final statusLabel = switch (worker.employmentStatus) {
      'active' => 'Active',
      'on_leave' => 'On leave',
      'inactive' => 'Inactive',
      _ => worker.employmentStatus,
    };
    return AppCard(
      child: Row(children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.onPrimaryContainer,
          child: Text(_initials(worker.fullName), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(worker.fullName, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('${worker.workerId} • ${worker.jobRole}', style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
          AppStatusBadge.colored(label: statusLabel, color: statusColor),
        ])),
      ]),
    );
  }

  Widget _detailsCard(BuildContext context, AppStore store, Worker worker) {
    final projectName = store.projectNameById(worker.assignedProjectId) ?? 'Unassigned';
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const AppSectionHeader(title: 'Worker details', subtitle: 'Personal and assignment information (stored locally).'),
        const SizedBox(height: AppSpacing.md),
        _row(context, 'Worker ID', worker.workerId),
        _row(context, 'Full name', worker.fullName),
        _row(context, 'Job role / trade', worker.jobRole),
        _row(context, 'Contact number', worker.contactNumber),
        _row(context, 'Assigned project', projectName),
        _row(context, 'Employment status', _statusLabel(worker.employmentStatus)),
      ]),
    );
  }

  Widget _attendanceHistoryCard(BuildContext context, Worker worker) {
    final records = _store.attendanceForWorker(worker.id);
    final present = records.where((r) => r.status == 'present').length;
    final absent = records.where((r) => r.status == 'absent').length;
    final half = records.where((r) => r.status == 'half_day').length;
    final total = records.length;
    final pct = total == 0 ? 0.0 : ((present + (half * 0.5)) / total) * 100;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppSectionHeader(
          title: 'Attendance history',
          subtitle: 'Worker-wise attendance calculated from stored records.',
          action: IconButton(onPressed: _loadingHistory ? null : _load, icon: const Icon(Icons.refresh), tooltip: 'Refresh'),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
          AppStatusBadge.colored(label: 'Present: $present', color: AppColors.success, compact: true),
          AppStatusBadge.colored(label: 'Absent: $absent', color: AppColors.error, compact: true),
          AppStatusBadge.colored(label: 'Half-day: $half', color: AppColors.warning, compact: true),
          AppStatusBadge.colored(label: 'Attendance: ${pct.toStringAsFixed(1)}%', color: AppColors.primary, compact: true),
        ]),
        const SizedBox(height: AppSpacing.md),
        if (_loadingHistory)
          const Padding(padding: EdgeInsets.all(AppSpacing.md), child: Center(child: CircularProgressIndicator()))
        else if (records.isEmpty)
          const Text('No attendance records found for this worker yet.')
        else
          ...records.take(30).map((r) => _historyRow(context, r)),
        if (records.length > 30)
          Padding(padding: const EdgeInsets.only(top: AppSpacing.xs), child: Text('Showing latest 30 of ${records.length} records.', style: Theme.of(context).textTheme.bodySmall)),
      ]),
    );
  }

  Widget _historyRow(BuildContext context, WorkerAttendance r) {
    final (label, color) = switch (r.status) {
      'present' => ('Present', AppColors.success),
      'absent' => ('Absent', AppColors.error),
      'half_day' => ('Half-day', AppColors.warning),
      _ => (r.status, Theme.of(context).colorScheme.outline),
    };
    final project = _store.projectNameById(r.projectId) ?? 'Unknown project';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        SizedBox(width: 100, child: Text(r.attendanceDate, style: Theme.of(context).textTheme.bodySmall)),
        Expanded(child: Text(project, style: Theme.of(context).textTheme.bodyMedium)),
        const SizedBox(width: AppSpacing.sm),
        AppStatusBadge.colored(label: label, color: color, compact: true),
      ]),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 170, child: Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
        Expanded(child: Text(value.isEmpty ? '-' : value, style: theme.textTheme.bodyMedium)),
      ]),
    );
  }

  String _statusLabel(String status) => switch (status) {
        'active' => 'Active',
        'on_leave' => 'On leave',
        'inactive' => 'Inactive',
        _ => status,
      };

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  Future<void> _confirmDelete(BuildContext context, Worker worker) async {
    final store = AppStore.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete worker?'),
        content: Text('Delete "${worker.fullName}" (${worker.workerId})? This removes the local worker record.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    await store.deleteWorker(worker.id);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Worker deleted.')));
  }
}