import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/worker_attendance.dart';
import '../../../state/app_store.dart';

class AttendanceStatsScreen extends StatefulWidget {
  const AttendanceStatsScreen({super.key});

  @override
  State<AttendanceStatsScreen> createState() => _AttendanceStatsScreenState();
}

class _AttendanceStatsScreenState extends State<AttendanceStatsScreen> {
  final AppStore _store = AppStore.instance;
  DateTime _selectedDate = DateTime.now();
  bool _loading = false;
  String _projectFilter = 'all';
  String _workerFilter = 'all';

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
    _load();
  }

  void _onStoreChanged() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    await _store.loadAllAttendance();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final summary = _store.dailyAttendanceSummary(_selectedDate);
    final percent = _store.attendancePercentage(summary);
    final projectSummaries = _store.projectAttendanceSummariesForDate(_selectedDate);
    final history = _filteredHistory();

    return ListView(
      children: [
        Row(children: [
          Expanded(child: Text('Attendance statistics', style: Theme.of(context).textTheme.titleMedium)),
          TextButton.icon(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh), label: const Text('Refresh')),
        ]),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ResponsiveBuilder(
            compact: (context) => Column(children: [
              _dateField(context),
              const SizedBox(height: AppSpacing.md),
              _projectDropdown(),
              const SizedBox(height: AppSpacing.md),
              _workerDropdown(),
            ]),
            medium: (context) => Column(children: [
              Row(children: [Expanded(child: _dateField(context)), const SizedBox(width: AppSpacing.md), Expanded(child: _projectDropdown())]),
              const SizedBox(height: AppSpacing.md),
              _workerDropdown(),
            ]),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ResponsiveBuilder(
          compact: (context) => Column(children: _summaryCards(summary, percent).map((w) => Padding(padding: const EdgeInsets.only(bottom: AppSpacing.md), child: w)).toList()),
          medium: (context) => Wrap(spacing: AppSpacing.md, runSpacing: AppSpacing.md, children: _summaryCards(summary, percent).map((w) => SizedBox(width: 260, child: w)).toList()),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const AppSectionHeader(title: 'Daily attendance breakdown', subtitle: 'Calculated from stored attendance records for the selected date.'),
            const SizedBox(height: AppSpacing.md),
            _barChart(context, summary),
            const SizedBox(height: AppSpacing.md),
            AppProgressBar(label: 'Attendance percentage (half-day = 0.5)', value: (percent / 100).clamp(0.0, 1.0), color: AppColors.success),
            const SizedBox(height: AppSpacing.xs),
            Text('${percent.toStringAsFixed(1)}% attendance • ${summary.marked}/${summary.total} workers marked', style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const AppSectionHeader(title: 'Project-wise workforce summary', subtitle: 'Assigned workers and attendance for the selected date (stored records).'),
            const SizedBox(height: AppSpacing.sm),
            if (projectSummaries.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.md), child: Text('No projects found.'))
            else
              ...projectSummaries.map((p) => _projectRow(context, p)),
          ]),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const AppSectionHeader(title: 'Worker-wise attendance history', subtitle: 'Filter by date, project, or worker. Based on actual stored attendance records.'),
            const SizedBox(height: AppSpacing.sm),
            if (_loading) const Padding(padding: EdgeInsets.all(AppSpacing.lg), child: Center(child: CircularProgressIndicator()))
            else if (history.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.md), child: Text('No attendance records match the selected filters.'))
            else
              ...history.take(100).map((r) => _historyTile(context, r)),
            if (history.length > 100)
              Padding(padding: const EdgeInsets.only(top: AppSpacing.sm), child: Text('Showing latest 100 of ${history.length} records.', style: Theme.of(context).textTheme.bodySmall)),
          ]),
        ),
      ],
    );
  }

  List<Widget> _summaryCards(AttendanceSummary summary, double percent) {
    return [
      _metric('Total registered workers', '${_store.workers.length}', Icons.groups_outlined, AppColors.info),
      _metric('Daily present workers', '${summary.present}', Icons.how_to_reg_outlined, AppColors.success),
      _metric('Daily absent workers', '${summary.absent}', Icons.person_off_outlined, AppColors.error),
      _metric('Half-day workers', '${summary.halfDay}', Icons.timelapse, AppColors.warning),
      _metric('Attendance percentage', '${percent.toStringAsFixed(1)}%', Icons.percent, AppColors.primary),
    ];
  }

  Widget _metric(String title, String value, IconData icon, Color color) {
    return AppCard(
      child: Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(AppSpacing.radiusSm)), child: Icon(icon, color: color)),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        ])),
      ]),
    );
  }

  Widget _dateField(BuildContext context) {
    final label = '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime(2100));
        if (picked == null) return;
        setState(() => _selectedDate = DateTime(picked.year, picked.month, picked.day));
      },
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InputDecorator(
        decoration: const InputDecoration(labelText: 'Filter by date', prefixIcon: Icon(Icons.calendar_today_outlined)),
        child: Text(label),
      ),
    );
  }

  Widget _projectDropdown() {
    final items = <DropdownMenuItem<String>>[
      const DropdownMenuItem(value: 'all', child: Text('All projects')),
      ..._store.projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))),
    ];
    return DropdownButtonFormField<String>(
      value: items.any((i) => i.value == _projectFilter) ? _projectFilter : 'all',
      decoration: const InputDecoration(labelText: 'Project filter', prefixIcon: Icon(Icons.apartment_outlined)),
      items: items,
      onChanged: (v) => setState(() => _projectFilter = v ?? 'all'),
    );
  }

  Widget _workerDropdown() {
    final items = <DropdownMenuItem<String>>[
      const DropdownMenuItem(value: 'all', child: Text('All workers')),
      ..._store.workers.map((w) => DropdownMenuItem(value: w.id, child: Text('${w.fullName} (${w.workerId})', overflow: TextOverflow.ellipsis))),
    ];
    return DropdownButtonFormField<String>(
      value: items.any((i) => i.value == _workerFilter) ? _workerFilter : 'all',
      decoration: const InputDecoration(labelText: 'Worker filter', prefixIcon: Icon(Icons.person_outline)),
      items: items,
      onChanged: (v) => setState(() => _workerFilter = v ?? 'all'),
    );
  }

  Widget _barChart(BuildContext context, AttendanceSummary s) {
    final maxVal = [s.present, s.absent, s.halfDay, s.unmarked, 1].reduce((a, b) => a > b ? a : b);
    Widget bar(String label, int value, Color color) {
      final h = (value / maxVal) * 120;
      return Expanded(
        child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          Text('$value', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          Container(height: h.clamp(4, 120), decoration: BoxDecoration(color: color.withOpacity(0.85), borderRadius: BorderRadius.circular(8))),
          const SizedBox(height: 8),
          Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        ]),
      );
    }

    return SizedBox(
      height: 180,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        bar('Present', s.present, AppColors.success),
        const SizedBox(width: AppSpacing.sm),
        bar('Absent', s.absent, AppColors.error),
        const SizedBox(width: AppSpacing.sm),
        bar('Half-day', s.halfDay, AppColors.warning),
        const SizedBox(width: AppSpacing.sm),
        bar('Unmarked', s.unmarked, Theme.of(context).colorScheme.outline),
      ]),
    );
  }

  Widget _projectRow(BuildContext context, ProjectAttendanceSummary p) {
    final s = p.summary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(p.projectName, style: Theme.of(context).textTheme.titleSmall)),
          Text('${p.attendancePercent.toStringAsFixed(0)}%', style: Theme.of(context).textTheme.bodySmall),
        ]),
        const SizedBox(height: 6),
        AppProgressBar(label: 'Marked ${s.marked}/${s.total} • P:${s.present} A:${s.absent} H:${s.halfDay}', value: s.total == 0 ? 0 : s.marked / s.total, color: AppColors.primary),
      ]),
    );
  }

  List<WorkerAttendance> _filteredHistory() {
    final selectedDateKey = AppStore.dateKey(_selectedDate);
    final list = _store.attendanceRecords.where((r) {
      if (r.attendanceDate != selectedDateKey) return false;
      if (_projectFilter != 'all' && r.projectId != _projectFilter) return false;
      if (_workerFilter != 'all' && r.workerId != _workerFilter) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Widget _historyTile(BuildContext context, WorkerAttendance r) {
    final worker = _store.getWorkerById(r.workerId);
    final projectName = _store.projectNameById(r.projectId) ?? 'Unknown project';
    final (label, color) = switch (r.status) {
      'present' => ('Present', AppColors.success),
      'absent' => ('Absent', AppColors.error),
      'half_day' => ('Half-day', AppColors.warning),
      _ => (r.status, Theme.of(context).colorScheme.outline),
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(backgroundColor: color.withOpacity(0.12), foregroundColor: color, child: Icon(_statusIcon(r.status), size: 18)),
      title: Text(worker?.fullName ?? 'Unknown worker'),
      subtitle: Text('$projectName • ${r.attendanceDate}${r.remarks.trim().isEmpty ? '' : '\nRemarks: ${r.remarks.trim()}'}'),
      trailing: AppStatusBadge.colored(label: label, color: color, compact: true),
      isThreeLine: r.remarks.trim().isNotEmpty,
    );
  }

  IconData _statusIcon(String status) => switch (status) {
        'present' => Icons.check_circle_outline,
        'absent' => Icons.cancel_outlined,
        'half_day' => Icons.timelapse,
        _ => Icons.help_outline,
      };
}