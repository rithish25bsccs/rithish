import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/daily_activity.dart';
import '../../../domain/entities/daily_report.dart';
import '../../../domain/entities/material_item.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/site_observation.dart';
import '../../../domain/entities/worker.dart';
import '../../../state/app_store.dart';
import '../daily_activities/activity_form_screen.dart';
import '../materials/material_form_screen.dart';
import '../observations/observation_form_screen.dart';
import '../projects/project_detail_screen.dart';
import '../reports/daily_progress_report_preview_screen.dart';
import '../workforce/worker_detail_screen.dart';

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final _store = AppStore.instance;
  final _queryController = TextEditingController();
  String _query = '';
  String _projectFilter = 'all';
  String _statusFilter = 'all';
  String _categoryFilter = 'all';
  DateTimeRange? _dateRange;
  bool _loadingReports = false;
  List<DailyReport> _allReports = const [];

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _loadReports() async {
    setState(() => _loadingReports = true);
    try {
      final reports = await _store.getAllReports();
      if (!mounted) return;
      setState(() => _allReports = reports);
    } finally {
      if (mounted) setState(() => _loadingReports = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          final results = _results();
          final hasFilters = _query.trim().isNotEmpty || _projectFilter != 'all' || _statusFilter != 'all' || _categoryFilter != 'all' || _dateRange != null;
          return ListView(
            padding: ResponsiveLayout.pagePadding(context),
            children: [
              const AppSectionHeader(
                title: 'Global search',
                subtitle: 'Search across projects, activities, workers, materials, observations, and daily reports.',
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(children: [
                  TextField(
                    controller: _queryController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Search records',
                      hintText: 'Project name, worker, material, task, observation, report...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _queryController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.clear),
                            ),
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ResponsiveBuilder(
                    compact: (_) => Column(children: [
                      _projectDropdown(),
                      const SizedBox(height: AppSpacing.md),
                      _dateRangeField(context),
                      const SizedBox(height: AppSpacing.md),
                      _statusDropdown(),
                      const SizedBox(height: AppSpacing.md),
                      _categoryDropdown(),
                    ]),
                    medium: (_) => Column(children: [
                      Row(children: [Expanded(child: _projectDropdown()), const SizedBox(width: AppSpacing.md), Expanded(child: _dateRangeField(context))]),
                      const SizedBox(height: AppSpacing.md),
                      Row(children: [Expanded(child: _statusDropdown()), const SizedBox(width: AppSpacing.md), Expanded(child: _categoryDropdown())]),
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      Text('${results.length} result${results.length == 1 ? '' : 's'}', style: Theme.of(context).textTheme.bodySmall),
                      if (hasFilters)
                        TextButton.icon(onPressed: _clearFilters, icon: const Icon(Icons.filter_alt_off_outlined), label: const Text('Clear filters')),
                      if (_loadingReports) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: AppSpacing.md),
              if (!hasFilters)
                const AppCard(
                  child: AppEmptyState(
                    icon: Icons.manage_search_outlined,
                    title: 'Start searching',
                    message: 'Enter a keyword or apply filters to find projects, activities, workers, materials, observations, and reports.',
                  ),
                )
              else if (results.isEmpty)
                AppCard(
                  child: AppEmptyState(
                    icon: Icons.search_off_outlined,
                    title: 'No results found',
                    message: 'No matching records were found. Try a different search term or clear filters.',
                    actionLabel: 'Clear filters',
                    onAction: _clearFilters,
                  ),
                )
              else
                ...results.map((r) => Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: _resultTile(context, r))),
            ],
          );
        },
      ),
    );
  }

  Widget _projectDropdown() {
    final projects = _store.projects;
    return DropdownButtonFormField<String>(
      value: projects.any((p) => p.id == _projectFilter) ? _projectFilter : 'all',
      decoration: const InputDecoration(labelText: 'Project', prefixIcon: Icon(Icons.apartment_outlined)),
      items: [
        const DropdownMenuItem(value: 'all', child: Text('All projects')),
        ...projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))),
      ],
      onChanged: (v) => setState(() => _projectFilter = v ?? 'all'),
    );
  }

  Widget _dateRangeField(BuildContext context) {
    final label = _dateRange == null
        ? 'Any date'
        : '${_fmtDate(_dateRange!.start)} to ${_fmtDate(_dateRange!.end)}';
    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
          initialDateRange: _dateRange ?? DateTimeRange(start: DateTime(now.year, now.month, 1), end: DateTime(now.year, now.month, now.day)),
        );
        if (picked == null) return;
        setState(() => _dateRange = DateTimeRange(
              start: DateTime(picked.start.year, picked.start.month, picked.start.day),
              end: DateTime(picked.end.year, picked.end.month, picked.end.day),
            ));
      },
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Date range',
          prefixIcon: const Icon(Icons.date_range_outlined),
          suffixIcon: _dateRange == null ? null : IconButton(onPressed: () => setState(() => _dateRange = null), icon: const Icon(Icons.clear)),
        ),
        child: Text(label, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  Widget _statusDropdown() {
    const items = <DropdownMenuItem<String>>[
      DropdownMenuItem(value: 'all', child: Text('All statuses')),
      DropdownMenuItem(value: 'planned', child: Text('Project: Planned')),
      DropdownMenuItem(value: 'active', child: Text('Project: Active')),
      DropdownMenuItem(value: 'on_hold', child: Text('Project: On hold')),
      DropdownMenuItem(value: 'completed', child: Text('Completed')),
      DropdownMenuItem(value: 'cancelled', child: Text('Project: Cancelled')),
      DropdownMenuItem(value: 'not_started', child: Text('Activity: Not started')),
      DropdownMenuItem(value: 'in_progress', child: Text('In progress')),
      DropdownMenuItem(value: 'delayed', child: Text('Activity: Delayed')),
      DropdownMenuItem(value: 'open', child: Text('Observation: Open')),
      DropdownMenuItem(value: 'resolved', child: Text('Observation: Resolved')),
      DropdownMenuItem(value: 'worker_active', child: Text('Worker: Active')),
      DropdownMenuItem(value: 'inactive', child: Text('Worker: Inactive')),
      DropdownMenuItem(value: 'on_leave', child: Text('Worker: On leave')),
      DropdownMenuItem(value: 'draft', child: Text('Report: Draft')),
      DropdownMenuItem(value: 'finalized', child: Text('Report: Finalized')),
      DropdownMenuItem(value: 'low_stock', child: Text('Material: Low stock')),
      DropdownMenuItem(value: 'in_stock', child: Text('Material: In stock')),
    ];
    return DropdownButtonFormField<String>(
      value: items.any((i) => i.value == _statusFilter) ? _statusFilter : 'all',
      decoration: const InputDecoration(labelText: 'Status', prefixIcon: Icon(Icons.tune_outlined)),
      items: items,
      onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
    );
  }

  Widget _categoryDropdown() {
    final categories = <String>{
      ...kObservationCategories,
      ..._store.materials.map((m) => m.category.trim()).where((c) => c.isNotEmpty),
    }.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return DropdownButtonFormField<String>(
      value: ['all', ...categories].contains(_categoryFilter) ? _categoryFilter : 'all',
      decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_outlined)),
      items: [
        const DropdownMenuItem(value: 'all', child: Text('All categories')),
        ...categories.map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))),
      ],
      onChanged: (v) => setState(() => _categoryFilter = v ?? 'all'),
    );
  }

  void _clearFilters() {
    _queryController.clear();
    setState(() {
      _query = '';
      _projectFilter = 'all';
      _statusFilter = 'all';
      _categoryFilter = 'all';
      _dateRange = null;
    });
  }

  List<_SearchResult> _results() {
    final q = _query.trim().toLowerCase();
    final hasFilters = q.isNotEmpty || _projectFilter != 'all' || _statusFilter != 'all' || _categoryFilter != 'all' || _dateRange != null;
    if (!hasFilters) return const [];

    bool matchesQuery(List<String> fields) {
      if (q.isEmpty) return true;
      final hay = fields.where((e) => e.trim().isNotEmpty).join(' ').toLowerCase();
      return hay.contains(q);
    }

    bool matchesProject(String? projectId) => _projectFilter == 'all' || projectId == _projectFilter;
    bool matchesStatus(String status, {String? type}) {
      if (_statusFilter == 'all') return true;
      if (_statusFilter == 'finalized') return status == 'finalized' || status == 'final';
      if (_statusFilter == 'worker_active') return type == 'worker' && status == 'active';
      return status == _statusFilter;
    }
    bool matchesCategory(String? category) {
      if (_categoryFilter == 'all') return true;
      return (category ?? '').toLowerCase() == _categoryFilter.toLowerCase();
    }
    bool matchesDate(DateTime? date) {
      if (_dateRange == null || date == null) return _dateRange == null;
      final d = DateTime(date.year, date.month, date.day);
      return !d.isBefore(_dateRange!.start) && !d.isAfter(_dateRange!.end);
    }
    bool matchesDateRange(DateTime? start, DateTime? end) {
      if (_dateRange == null) return true;
      if (start == null && end == null) return false;
      final s = DateTime((start ?? end!).year, (start ?? end!).month, (start ?? end!).day);
      final e = DateTime((end ?? start!).year, (end ?? start!).month, (end ?? start!).day);
      return !e.isBefore(_dateRange!.start) && !s.isAfter(_dateRange!.end);
    }

    final items = <_SearchResult>[];

    for (final p in _store.projects) {
      final status = p.status.name;
      if (!matchesProject(p.id)) continue;
      if (!matchesStatus(status)) continue;
      if (_categoryFilter != 'all') continue; // projects have no category
      if (!matchesDateRange(p.startDate, p.expectedCompletionDate)) continue;
      if (!matchesQuery([p.name, p.location, p.clientName, p.siteSupervisor, p.description, p.status.label])) continue;
      items.add(_SearchResult(
        type: 'Project',
        title: p.name,
        subtitle: '${p.location}  ${p.status.label}',
        status: p.status.label,
        date: p.startDate,
        projectId: p.id,
        icon: Icons.apartment_outlined,
        payload: p,
      ));
    }

    for (final a in _store.activities) {
      if (!matchesProject(a.projectId)) continue;
      if (!matchesStatus(a.status)) continue;
      if (_categoryFilter != 'all') continue;
      if (!matchesDate(a.date)) continue;
      final projectName = _store.projectNameById(a.projectId) ?? 'Unknown project';
      if (!matchesQuery([a.title, a.description, a.assignedPerson, projectName, a.status, a.priority])) continue;
      items.add(_SearchResult(
        type: 'Activity',
        title: a.title,
        subtitle: '$projectName  ${_activityStatusLabel(a.status)}  ${_fmtDate(a.date)}',
        status: _activityStatusLabel(a.status),
        date: a.date,
        projectId: a.projectId,
        icon: Icons.assignment_outlined,
        payload: a,
      ));
    }

    for (final w in _store.workers) {
      if (_projectFilter != 'all' && w.assignedProjectId != _projectFilter) continue;
      if (!matchesStatus(w.employmentStatus, type: 'worker')) continue;
      if (_categoryFilter != 'all') continue;
      if (_dateRange != null) continue; // workers have no date
      final projectName = _store.projectNameById(w.assignedProjectId) ?? 'Unassigned';
      if (!matchesQuery([w.fullName, w.workerId, w.jobRole, w.contactNumber, projectName, w.employmentStatus])) continue;
      items.add(_SearchResult(
        type: 'Worker',
        title: w.fullName,
        subtitle: '${w.workerId}  ${w.jobRole}  $projectName',
        status: _workerStatusLabel(w.employmentStatus),
        date: null,
        projectId: w.assignedProjectId,
        icon: Icons.groups_outlined,
        payload: w,
      ));
    }

    for (final m in _store.materials) {
      if (_projectFilter != 'all') continue; // materials are inventory (not project-specific)
      final stockStatus = m.isLowStock ? 'low_stock' : 'in_stock';
      if (!matchesStatus(stockStatus)) continue;
      if (!matchesCategory(m.category)) continue;
      if (_dateRange != null) continue;
      if (!matchesQuery([m.name, m.category, m.unit, m.supplierName, m.notes])) continue;
      items.add(_SearchResult(
        type: 'Material',
        title: m.name,
        subtitle: '${m.category}  ${_fmtQty(m.availableQuantity)} ${m.unit} available',
        status: m.isLowStock ? 'Low stock' : 'In stock',
        date: null,
        projectId: null,
        icon: Icons.inventory_2_outlined,
        payload: m,
      ));
    }

    for (final o in _store.observations) {
      if (!matchesProject(o.projectId)) continue;
      if (!matchesStatus(o.resolutionStatus)) continue;
      if (!matchesCategory(o.category)) continue;
      if (!matchesDate(o.observedAt)) continue;
      final projectName = _store.projectNameById(o.projectId) ?? 'Unknown project';
      if (!matchesQuery([o.title, o.description, o.category, o.priority, o.resolutionStatus, projectName])) continue;
      items.add(_SearchResult(
        type: 'Observation',
        title: o.title,
        subtitle: '$projectName  ${o.category}  ${_fmtDate(o.observedAt)}',
        status: _observationStatusLabel(o.resolutionStatus),
        date: o.observedAt,
        projectId: o.projectId,
        icon: Icons.fact_check_outlined,
        payload: o,
      ));
    }

    for (final r in _allReports) {
      if (!matchesProject(r.projectId)) continue;
      final status = _reportStatus(r.status);
      if (!matchesStatus(status)) continue;
      if (_categoryFilter != 'all') continue;
      if (!matchesDate(r.reportDate)) continue;
      final projectName = _store.projectNameById(r.projectId) ?? 'Unknown project';
      if (!matchesQuery([projectName, r.summary, r.weatherCondition, r.supervisorRemarks, r.additionalUpdates, r.status, _fmtDate(r.reportDate)])) continue;
      items.add(_SearchResult(
        type: 'Report',
        title: 'Daily report  ${_fmtDate(r.reportDate)}',
        subtitle: '$projectName  ${status == 'finalized' ? 'Finalized' : 'Draft'}',
        status: status == 'finalized' ? 'Finalized' : 'Draft',
        date: r.reportDate,
        projectId: r.projectId,
        icon: Icons.description_outlined,
        payload: r,
      ));
    }

    items.sort((a, b) {
      final ad = a.date;
      final bd = b.date;
      if (ad == null && bd == null) return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      if (ad == null) return 1;
      if (bd == null) return -1;
      final cmp = bd.compareTo(ad);
      if (cmp != 0) return cmp;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return items;
  }

  Widget _resultTile(BuildContext context, _SearchResult r) {
    final theme = Theme.of(context);
    return AppCard(
      child: InkWell(
        borderRadius: AppSpacing.borderRadiusLg,
        onTap: () => _openResult(r),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
              child: Icon(r.icon),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(999)),
                  child: Text(r.type, style: theme.textTheme.labelSmall),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (r.status != null) Flexible(child: Text(r.status!, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant), overflow: TextOverflow.ellipsis)),
              ]),
              const SizedBox(height: 4),
              Text(r.title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(r.subtitle, style: theme.textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
            ])),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }

  Future<void> _openResult(_SearchResult r) async {
    final payload = r.payload;
    if (payload is Project) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProjectDetailScreen(projectId: payload.id)));
      return;
    }
    if (payload is DailyActivity) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ActivityFormScreen(activity: payload)));
      return;
    }
    if (payload is Worker) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => WorkerDetailScreen(workerId: payload.id)));
      return;
    }
    if (payload is MaterialItem) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => MaterialFormScreen(material: payload)));
      return;
    }
    if (payload is SiteObservation) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ObservationFormScreen(observation: payload)));
      return;
    }
    if (payload is DailyReport) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => DailyProgressReportPreviewScreen(projectId: payload.projectId, reportDate: payload.reportDate)));
      return;
    }
  }

  static String _fmtDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static String _fmtQty(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  static String _activityStatusLabel(String s) => switch (s) { 'completed' => 'Completed', 'in_progress' => 'In progress', 'delayed' => 'Delayed', _ => 'Not started' };
  static String _workerStatusLabel(String s) => switch (s) { 'active' => 'Active', 'on_leave' => 'On leave', _ => 'Inactive' };
  static String _observationStatusLabel(String s) => switch (s) { 'resolved' => 'Resolved', 'in_progress' => 'In progress', _ => 'Open' };
  static String _reportStatus(String s) {
    final v = s.trim().toLowerCase();
    return (v == 'final' || v == 'finalized') ? 'finalized' : 'draft';
  }
}

class _SearchResult {
  const _SearchResult({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.date,
    required this.projectId,
    required this.icon,
    required this.payload,
  });

  final String type;
  final String title;
  final String subtitle;
  final String? status;
  final DateTime? date;
  final String? projectId;
  final IconData icon;
  final Object payload;
}