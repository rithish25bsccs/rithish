import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/worker.dart';
import '../../../domain/entities/worker_attendance.dart';
import '../../../state/app_store.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final AppStore _store = AppStore.instance;
  DateTime _selectedDate = DateTime.now();
  String? _selectedProjectId;
  bool _loading = false;
  final Map<String, TextEditingController> _remarkControllers = {};
  final Set<String> _savingWorkerIds = {};

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
    _initSelection();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    for (final c in _remarkControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _initSelection() {
    final projects = _store.projects;
    if (projects.isNotEmpty) {
      _selectedProjectId = projects.first.id;
      _load();
    }
  }

  Future<void> _load() async {
    final projectId = _selectedProjectId;
    if (projectId == null) return;
    setState(() => _loading = true);
    await _store.loadAttendanceForProjectDate(projectId: projectId, date: _selectedDate);
    if (!mounted) return;
    _syncControllers();
    setState(() => _loading = false);
  }

  void _syncControllers() {
    for (final w in _workersForSelectedProject()) {
      final rec = _recordForWorker(w.id);
      final text = rec?.remarks ?? '';
      final existing = _remarkControllers[w.id];
      if (existing == null) {
        _remarkControllers[w.id] = TextEditingController(text: text);
      } else if (existing.text != text && !_savingWorkerIds.contains(w.id)) {
        existing.text = text;
      }
    }
  }

  List<Worker> _workersForSelectedProject() {
    // Show registered workers for attendance marking. Workers assigned to the selected
    // project are shown first; others remain visible so attendance can still be recorded.
    final projectId = _selectedProjectId;
    if (projectId == null) return const [];
    final list = _store.workers.toList()
      ..sort((a, b) {
        final aMatch = a.assignedProjectId == projectId ? 0 : 1;
        final bMatch = b.assignedProjectId == projectId ? 0 : 1;
        final byMatch = aMatch.compareTo(bMatch);
        if (byMatch != 0) return byMatch;
        return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
      });
    return list;
  }

  WorkerAttendance? _recordForWorker(String workerId) {
    final projectId = _selectedProjectId;
    if (projectId == null) return null;
    return _store.attendanceFor(workerId: workerId, projectId: projectId, date: _selectedDate);
  }

  @override
  Widget build(BuildContext context) {
    final projects = _store.projects;
    final workers = _workersForSelectedProject();
    final selectedProject = projects.where((p) => p.id == _selectedProjectId).cast<Project?>().firstWhere((p) => p != null, orElse: () => null);
    final summary = _selectedProjectId == null
        ? const AttendanceSummary(present: 0, absent: 0, halfDay: 0, marked: 0, unmarked: 0, total: 0)
        : _store.attendanceSummaryForProjectDate(projectId: _selectedProjectId!, date: _selectedDate, workers: workers);

    return ListView(
      children: [
        const AppSectionHeader(
          title: 'Daily workforce attendance',
          subtitle: 'Select a project and date, then mark worker attendance. Records are stored locally.',
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ResponsiveBuilder(
            compact: (context) => Column(children: [
              _datePickerField(context),
              const SizedBox(height: AppSpacing.md),
              _projectDropdown(projects),
            ]),
            medium: (context) => Row(children: [
              Expanded(child: _datePickerField(context)),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: _projectDropdown(projects)),
            ]),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _SummaryRow(summary: summary),
        const SizedBox(height: AppSpacing.md),
        if (projects.isEmpty)
          const AppCard(
            child: AppEmptyState(
              icon: Icons.apartment_outlined,
              title: 'No projects available',
              message: 'Create a project first, then assign workers and record attendance.',
            ),
          )
        else if (_selectedProjectId == null)
          const AppCard(
            child: AppEmptyState(icon: Icons.event_available_outlined, title: 'Select a project', message: 'Choose a project to display workers and mark attendance.'),
          )
        else if (_store.workersLoading || _loading)
          const Padding(padding: EdgeInsets.all(AppSpacing.xl), child: Center(child: CircularProgressIndicator()))
        else if (workers.isEmpty)
          AppCard(
            child: AppEmptyState(
              icon: Icons.group_off_outlined,
              title: 'No workers assigned to this project',
              message: 'Register workers and assign them to "${selectedProject?.name ?? 'this project'}" to mark attendance.',
            ),
          )
        else ...[
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(child: Text('Workers (${workers.length})', style: Theme.of(context).textTheme.titleMedium)),
                TextButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Refresh')),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...workers.map((w) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _AttendanceWorkerCard(
                  worker: w,
                  record: _recordForWorker(w.id),
                  remarkController: _remarkControllers[w.id] ??= TextEditingController(text: _recordForWorker(w.id)?.remarks ?? ''),
                  saving: _savingWorkerIds.contains(w.id),
                  onStatusChanged: (status) => _saveAttendance(w, status),
                  onSaveRemarks: () => _saveRemarks(w),
                ),
              )),
        ],
      ],
    );
  }

  Widget _datePickerField(BuildContext context) {
    final label = '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );
        if (picked == null) return;
        setState(() => _selectedDate = DateTime(picked.year, picked.month, picked.day));
        await _load();
      },
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InputDecorator(
        decoration: const InputDecoration(labelText: 'Attendance date', prefixIcon: Icon(Icons.calendar_today_outlined)),
        child: Text(label),
      ),
    );
  }

  Widget _projectDropdown(List<Project> projects) {
    return DropdownButtonFormField<String>(
      value: _selectedProjectId,
      decoration: const InputDecoration(labelText: 'Construction project', prefixIcon: Icon(Icons.apartment_outlined)),
      items: projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) async {
        setState(() => _selectedProjectId = v);
        await _load();
      },
    );
  }

  Future<void> _saveAttendance(Worker worker, String status) async {
    final projectId = _selectedProjectId;
    if (projectId == null) return;
    setState(() => _savingWorkerIds.add(worker.id));
    try {
      final remarks = _remarkControllers[worker.id]?.text ?? '';
      await _store.upsertAttendance(workerId: worker.id, projectId: projectId, date: _selectedDate, status: status, remarks: remarks);
      _syncControllers();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save attendance. Please try again.')));
    } finally {
      if (mounted) setState(() => _savingWorkerIds.remove(worker.id));
    }
  }

  Future<void> _saveRemarks(Worker worker) async {
    final projectId = _selectedProjectId;
    if (projectId == null) return;
    final existing = _recordForWorker(worker.id);
    if (existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mark attendance status first, then save remarks.')));
      return;
    }
    await _saveAttendance(worker, existing.status);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attendance remarks saved.')));
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.summary});
  final AttendanceSummary summary;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          _pill(context, 'Present', '${summary.present}', AppColors.success),
          _pill(context, 'Absent', '${summary.absent}', AppColors.error),
          _pill(context, 'Half-day', '${summary.halfDay}', AppColors.warning),
          _pill(context, 'Marked', '${summary.marked}/${summary.total}', Theme.of(context).colorScheme.primary),
          _pill(context, 'Unmarked', '${summary.unmarked}', Theme.of(context).colorScheme.outline),
        ],
      ),
    );
  }

  Widget _pill(BuildContext context, String label, String value, Color color) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600)),
        const SizedBox(width: 6),
        Text(value, style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _AttendanceWorkerCard extends StatelessWidget {
  const _AttendanceWorkerCard({
    required this.worker,
    required this.record,
    required this.remarkController,
    required this.saving,
    required this.onStatusChanged,
    required this.onSaveRemarks,
  });

  final Worker worker;
  final WorkerAttendance? record;
  final TextEditingController remarkController;
  final bool saving;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onSaveRemarks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = record?.status;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(worker.fullName, style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text('${worker.workerId} - ${worker.jobRole}', style: theme.textTheme.bodySmall),
          ])),
          if (saving)
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          else
            _statusChip(context, status),
        ]),
        const SizedBox(height: AppSpacing.md),
        Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
          ChoiceChip(label: const Text('Present'), selected: status == 'present', onSelected: saving ? null : (_) => onStatusChanged('present')),
          ChoiceChip(label: const Text('Absent'), selected: status == 'absent', onSelected: saving ? null : (_) => onStatusChanged('absent')),
          ChoiceChip(label: const Text('Half-day'), selected: status == 'half_day', onSelected: saving ? null : (_) => onStatusChanged('half_day')),
        ]),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: remarkController,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'Attendance remarks',
            hintText: 'Optional note (late arrival, site issue, leave reason...)',
            suffixIcon: IconButton(
              tooltip: 'Save remarks',
              onPressed: saving ? null : onSaveRemarks,
              icon: const Icon(Icons.save_outlined),
            ),
          ),
        ),
        if (record != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text('Last updated: ${_fmt(record!.updatedAt)}', style: theme.textTheme.bodySmall),
        ] else ...[
          const SizedBox(height: AppSpacing.xs),
          Text('Not marked yet for this date.', style: theme.textTheme.bodySmall),
        ],
      ]),
    );
  }

  Widget _statusChip(BuildContext context, String? status) {
    final (label, color) = switch (status) {
      'present' => ('Present', AppColors.success),
      'absent' => ('Absent', AppColors.error),
      'half_day' => ('Half-day', AppColors.warning),
      _ => ('Unmarked', Theme.of(context).colorScheme.outline),
    };
    return AppStatusBadge.colored(label: label, color: color, compact: true);
  }

  String _fmt(DateTime d) {
    final local = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  }
}