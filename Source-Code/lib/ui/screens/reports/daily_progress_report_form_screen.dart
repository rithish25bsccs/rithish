import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/daily_report.dart';
import '../../../domain/entities/project.dart';
import '../../../state/app_store.dart';

class DailyProgressReportFormScreen extends StatefulWidget {
  const DailyProgressReportFormScreen({super.key, this.initialProjectId, this.initialDate});

  final String? initialProjectId;
  final DateTime? initialDate;

  @override
  State<DailyProgressReportFormScreen> createState() => _DailyProgressReportFormScreenState();
}

class _DailyProgressReportFormScreenState extends State<DailyProgressReportFormScreen> {
  final _store = AppStore.instance;
  final _formKey = GlobalKey<FormState>();
  final _weatherController = TextEditingController();
  final _summaryController = TextEditingController();
  final _remarksController = TextEditingController();
  final _additionalController = TextEditingController();

  String? _projectId;
  DateTime _date = DateTime.now();
  String _status = 'draft';
  bool _loading = true;
  bool _saving = false;
  bool _loadedOnce = false;
  DailyProgressReportData? _data;
  DailyReport? _existing;

  @override
  void initState() {
    super.initState();
    _projectId = widget.initialProjectId;
    _date = DateTime((widget.initialDate ?? DateTime.now()).year, (widget.initialDate ?? DateTime.now()).month, (widget.initialDate ?? DateTime.now()).day);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _weatherController.dispose();
    _summaryController.dispose();
    _remarksController.dispose();
    _additionalController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final projects = _store.projects;
    _projectId ??= projects.isNotEmpty ? projects.first.id : null;
    if (_projectId == null) {
      setState(() { _loading = false; _data = null; _existing = null; });
      return;
    }
    setState(() => _loading = true);
    try {
      final data = await _store.loadDailyProgressReportData(projectId: _projectId!, date: _date);
      final existing = await _store.getDailyReportForProjectDate(projectId: _projectId!, date: _date);
      if (!mounted) return;
      setState(() {
        _data = data;
        _existing = existing;
        _status = (existing?.status == 'final') ? 'finalized' : (existing?.status ?? _status);
        _weatherController.text = existing?.weatherCondition ?? _prefillWeather(data);
        if (!_loadedOnce || existing != null) {
          _summaryController.text = existing?.summary ?? _defaultSummary(data);
          _remarksController.text = existing?.supervisorRemarks ?? '';
          _additionalController.text = existing?.additionalUpdates ?? '';
        }
        _loadedOnce = true;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not load report data.')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _prefillWeather(DailyProgressReportData data) {
    if (data.weatherObservations.isEmpty) return '';
    return data.weatherObservations.map((o) => o.title).join('; ');
  }

  String _defaultSummary(DailyProgressReportData data) {
    return 'Completed ${data.completedActivities.length}, in-progress ${data.inProgressActivities.length}, pending/delayed ${data.pendingOrDelayedActivities.length}. Attendance marked ${data.attendanceRecords.length}. Material entries ${data.materialUsage.length}.';
  }

  @override
  Widget build(BuildContext context) {
    final projects = _store.projects;
    return Scaffold(
      appBar: AppBar(title: const Text('Daily progress report')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : projects.isEmpty
              ? const ResponsiveContent(child: AppEmptyState(icon: Icons.apartment_outlined, title: 'No projects available', message: 'Create a project first, then generate a daily report.'))
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: ResponsiveLayout.pagePadding(context),
                    children: [
                      const AppSectionHeader(
                        title: 'Compile daily progress report',
                        subtitle: 'Auto-collects stored project records for the selected project/date. Review and add supervisor remarks before saving.',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _selectorCard(projects),
                      const SizedBox(height: AppSpacing.lg),
                      if (_data != null) ...[
                        _projectInfoCard(_data!),
                        const SizedBox(height: AppSpacing.md),
                        _activitiesCard(_data!),
                        const SizedBox(height: AppSpacing.md),
                        _attendanceCard(_data!),
                        const SizedBox(height: AppSpacing.md),
                        _materialsCard(_data!),
                        const SizedBox(height: AppSpacing.md),
                        _photosCard(_data!),
                        const SizedBox(height: AppSpacing.md),
                        _observationsCard(_data!),
                        const SizedBox(height: AppSpacing.md),
                        _manualInputsCard(),
                        const SizedBox(height: AppSpacing.xl),
                        Row(children: [
                          Expanded(child: OutlinedButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel'))),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(child: AppButton(label: _existing == null ? 'Save report' : 'Update report', icon: Icons.save_outlined, isLoading: _saving, onPressed: _saving ? null : _save)),
                        ]),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _selectorCard(List<Project> projects) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Report setup', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: AppSpacing.md),
        ResponsiveBuilder(
          compact: (_) => Column(children: [_projectDropdown(projects), const SizedBox(height: AppSpacing.md), _dateField(context)]),
          medium: (_) => Row(children: [Expanded(child: _projectDropdown(projects)), const SizedBox(width: AppSpacing.md), Expanded(child: _dateField(context))]),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text('Changing project/date reloads the report from existing stored records (no records are duplicated).', style: TextStyle(fontSize: 12)),
      ]),
    );
  }

  Widget _projectDropdown(List<Project> projects) {
    return DropdownButtonFormField<String>(
      value: projects.any((p) => p.id == _projectId) ? _projectId : null,
      decoration: const InputDecoration(labelText: 'Project *', prefixIcon: Icon(Icons.apartment_outlined)),
      items: projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) async { setState(() => _projectId = v); await _load(); },
      validator: (v) => (v == null || v.isEmpty) ? 'Select a project.' : null,
    );
  }

  Widget _dateField(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2100));
        if (picked == null) return;
        setState(() => _date = DateTime(picked.year, picked.month, picked.day));
        await _load();
      },
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InputDecorator(
        decoration: const InputDecoration(labelText: 'Report date *', prefixIcon: Icon(Icons.calendar_today_outlined)),
        child: Text(_fmtDate(_date)),
      ),
    );
  }

  Widget _projectInfoCard(DailyProgressReportData data) {
    final p = data.project;
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title('1. Project information'),
      _kv('Project', p.name),
      _kv('Location', p.location),
      _kv('Client', p.clientName),
      _kv('Supervisor', p.siteSupervisor),
      _kv('Status', p.status.label),
    ]));
  }

  Widget _activitiesCard(DailyProgressReportData data) {
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title('2-4. Construction activities'),
      _kv('Completed', '${data.completedActivities.length}'),
      _kv('In progress', '${data.inProgressActivities.length}'),
      _kv('Pending / delayed', '${data.pendingOrDelayedActivities.length}'),
      const SizedBox(height: AppSpacing.sm),
      if (data.completedActivities.isEmpty && data.inProgressActivities.isEmpty && data.pendingOrDelayedActivities.isEmpty)
        const Text('No activities recorded for this date.')
      else ...[
        ..._activityList('Completed', data.completedActivities),
        ..._activityList('In progress', data.inProgressActivities),
        ..._activityList('Pending/Delayed', data.pendingOrDelayedActivities),
      ],
    ]));
  }

  Iterable<Widget> _activityList(String label, List items) {
    if (items.isEmpty) return const [];
    return [
      Padding(padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: 4), child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
      for (final a in items.take(10)) Text('- ${a.title} (${a.completionPercent}%)', style: Theme.of(context).textTheme.bodySmall),
    ];
  }

  Widget _attendanceCard(DailyProgressReportData data) {
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title('5. Workforce attendance'),
      _kv('Present', '${data.presentCount}'),
      _kv('Absent', '${data.absentCount}'),
      _kv('Half-day', '${data.halfDayCount}'),
      _kv('Marked records', '${data.attendanceRecords.length}'),
      if (data.attendanceRecords.isEmpty) const Padding(padding: EdgeInsets.only(top: AppSpacing.xs), child: Text('No attendance records for this date.')),
    ]));
  }

  Widget _materialsCard(DailyProgressReportData data) {
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title('6. Material consumption'),
      if (data.materialUsage.isEmpty)
        const Text('No material consumption recorded for this date.')
      else
        for (final m in data.materialUsage.take(20))
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('- ${m.materialName}: ${_fmtQty(m.quantityUsed)} ${m.unit}${m.description.trim().isEmpty ? '' : ' ? ${m.description.trim()}'}', style: Theme.of(context).textTheme.bodySmall),
          ),
    ]));
  }

  Widget _photosCard(DailyProgressReportData data) {
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title('7. Site photographs'),
      _kv('Photos attached (this date)', '${data.photos.length}'),
      if (data.photos.isEmpty)
        const Text('No site photographs for this date.')
      else
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: data.photos.take(10).length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, i) {
              final photo = data.photos[i];
              final b64 = photo.imageBase64;
              Widget img = Container(width: 96, color: Theme.of(context).colorScheme.surfaceContainerHigh, child: const Icon(Icons.photo_outlined));
              if (b64 != null && b64.isNotEmpty) {
                try { img = Image.memory(base64Decode(b64), width: 96, height: 96, fit: BoxFit.cover); } catch (_) {}
              }
              return ClipRRect(borderRadius: BorderRadius.circular(AppSpacing.radiusSm), child: SizedBox(width: 96, height: 96, child: img));
            },
          ),
        ),
    ]));
  }

  Widget _observationsCard(DailyProgressReportData data) {
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title('8-9. Site observations / weather conditions'),
      if (data.observations.isEmpty)
        const Text('No site observations recorded for this date.')
      else
        for (final o in data.observations.take(20))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('- [${o.category}] ${o.title} (${o.resolutionStatus})${o.description.trim().isEmpty ? '' : ' ? ${o.description.trim()}'}', style: Theme.of(context).textTheme.bodySmall),
          ),
    ]));
  }

  Widget _manualInputsCard() {
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title('10. Supervisor remarks and report details'),
      const SizedBox(height: AppSpacing.sm),
      TextFormField(
        controller: _weatherController,
        decoration: const InputDecoration(labelText: 'Weather conditions *', hintText: 'e.g. Sunny, light rain in afternoon', prefixIcon: Icon(Icons.wb_sunny_outlined)),
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Weather conditions are required.' : null,
      ),
      const SizedBox(height: AppSpacing.md),
      TextFormField(
        controller: _summaryController,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(labelText: 'Daily summary *', hintText: 'Overall progress summary for the day', alignLabelWithHint: true),
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Summary is required.' : null,
      ),
      const SizedBox(height: AppSpacing.md),
      TextFormField(
        controller: _remarksController,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(labelText: 'Supervisor remarks *', hintText: 'Key remarks, issues, instructions...', alignLabelWithHint: true),
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Supervisor remarks are required.' : null,
      ),
      const SizedBox(height: AppSpacing.md),
      TextFormField(
        controller: _additionalController,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(labelText: 'Additional updates (optional)', hintText: 'Any extra updates not captured above', alignLabelWithHint: true),
      ),
      const SizedBox(height: AppSpacing.md),
      DropdownButtonFormField<String>(
        value: _status == 'final' ? 'finalized' : _status,
        decoration: const InputDecoration(labelText: 'Report status *'),
        items: const [
          DropdownMenuItem(value: 'draft', child: Text('Draft')),
          DropdownMenuItem(value: 'finalized', child: Text('Finalized')),
        ],
        onChanged: (v) => setState(() => _status = v ?? 'draft'),
      ),
    ]));
  }

  Widget _title(String text) => Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: Text(text, style: Theme.of(context).textTheme.titleMedium));
  Widget _kv(String k, String v) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 140, child: Text(k, style: const TextStyle(fontWeight: FontWeight.w600))), Expanded(child: Text(v))]));

  Future<void> _save() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid || _projectId == null) return;
    setState(() => _saving = true);
    try {
      final saved = await _store.saveDailyProgressReport(
        existing: _existing,
        projectId: _projectId!,
        date: _date,
        weatherCondition: _weatherController.text,
        summary: _summaryController.text,
        supervisorRemarks: _remarksController.text,
        additionalUpdates: _additionalController.text,
        status: _status,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report saved.')));
      Navigator.pop(context, {'projectId': saved.projectId, 'reportDate': saved.reportDate});
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save report.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _fmtDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static String _fmtQty(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }
}
