import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/site_observation.dart';
import '../../../state/app_store.dart';
import 'observation_form_screen.dart';

class ObservationsScreen extends StatefulWidget {
  const ObservationsScreen({super.key, this.initialProjectId, this.embed = false});

  final String? initialProjectId;
  final bool embed;

  @override
  State<ObservationsScreen> createState() => _ObservationsScreenState();
}

class _ObservationsScreenState extends State<ObservationsScreen> {
  final _store = AppStore.instance;
  String _projectFilter = 'all';
  String _categoryFilter = 'all';
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _projectFilter = widget.initialProjectId ?? 'all';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final projects = _store.projects;
        final items = _filtered();
        final content = ListView(
          children: [
            if (!widget.embed)
              const AppSectionHeader(
                title: 'Site observations & updates',
                subtitle: 'Document delays, weather, safety, quality, equipment issues, and general site remarks.',
              ),
            if (!widget.embed) const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ResponsiveBuilder(
                  compact: (_) => Column(children: [
                    _projectDropdown(projects),
                    const SizedBox(height: AppSpacing.md),
                    _categoryDropdown(),
                    const SizedBox(height: AppSpacing.md),
                    _statusDropdown(),
                  ]),
                  medium: (_) => Row(children: [
                    Expanded(child: _projectDropdown(projects)),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: _categoryDropdown()),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: _statusDropdown()),
                  ]),
                ),
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: projects.isEmpty ? null : () => _openForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add observation'),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_store.observationsLoading)
              const Padding(padding: EdgeInsets.all(AppSpacing.xl), child: Center(child: CircularProgressIndicator()))
            else if (_store.observationsError != null)
              AppCard(child: AppEmptyState(icon: Icons.error_outline, title: 'Unable to load observations', message: _store.observationsError!, actionLabel: 'Retry', onAction: _store.loadObservations))
            else if (items.isEmpty)
              AppCard(child: AppEmptyState(icon: Icons.fact_check_outlined, title: 'No observations yet', message: 'Record site observations, delays, weather, safety or quality updates to keep project records complete.', actionLabel: projects.isEmpty ? null : 'Add observation', onAction: projects.isEmpty ? null : _openForm))
            else
              ...items.map((o) => Padding(padding: const EdgeInsets.only(bottom: AppSpacing.md), child: _observationCard(context, o))),
          ],
        );
        if (widget.embed) return content;
        return content;
      },
    );
  }

  List<SiteObservation> _filtered() {
    return _store.observations.where((o) {
      final projectOk = _projectFilter == 'all' || o.projectId == _projectFilter;
      final categoryOk = _categoryFilter == 'all' || o.category == _categoryFilter;
      final statusOk = _statusFilter == 'all' || o.resolutionStatus == _statusFilter;
      return projectOk && categoryOk && statusOk;
    }).toList();
  }

  Widget _projectDropdown(List<Project> projects) {
    final items = <DropdownMenuItem<String>>[const DropdownMenuItem(value: 'all', child: Text('All projects'))];
    for (final p in projects) { items.add(DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))); }
    final value = items.any((i) => i.value == _projectFilter) ? _projectFilter : 'all';
    return DropdownButtonFormField<String>(value: value, decoration: const InputDecoration(labelText: 'Project'), items: items, onChanged: (v) => setState(() => _projectFilter = v ?? 'all'));
  }

  Widget _categoryDropdown() {
    return DropdownButtonFormField<String>(
      value: _categoryFilter,
      decoration: const InputDecoration(labelText: 'Category'),
      items: [const DropdownMenuItem(value: 'all', child: Text('All categories')), ...kObservationCategories.map((c) => DropdownMenuItem(value: c, child: Text(c)))],
      onChanged: (v) => setState(() => _categoryFilter = v ?? 'all'),
    );
  }

  Widget _statusDropdown() {
    return DropdownButtonFormField<String>(
      value: _statusFilter,
      decoration: const InputDecoration(labelText: 'Resolution status'),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('All statuses')),
        DropdownMenuItem(value: 'open', child: Text('Open')),
        DropdownMenuItem(value: 'in_progress', child: Text('In progress')),
        DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
      ],
      onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
    );
  }

  Widget _observationCard(BuildContext context, SiteObservation o) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(o.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text('${_store.projectNameById(o.projectId) ?? 'Unknown project'} • ${_fmtDateTime(o.observedAt)}', style: theme.textTheme.bodySmall),
          ])),
          PopupMenuButton<String>(
            onSelected: (v) => _handleAction(v, o),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit / update')),
              PopupMenuItem(value: 'resolved', child: Text('Mark resolved')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ]),
        const SizedBox(height: AppSpacing.sm),
        Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
          AppStatusBadge(status: AppStatus.neutral(o.category), compact: true),
          AppStatusBadge(status: _priorityStatus(o.priority), compact: true),
          AppStatusBadge(status: _resolutionBadge(o.resolutionStatus), compact: true),
        ]),
        const SizedBox(height: AppSpacing.md),
        Text(o.description, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
      ]),
    );
  }

  AppStatus _priorityStatus(String p) => switch (p) {
    'critical' => AppStatus.error('Critical'),
    'high' => AppStatus.warning('High'),
    'low' => AppStatus.info('Low'),
    _ => AppStatus.neutral('Medium'),
  };

  AppStatus _resolutionBadge(String s) => switch (s) {
    'resolved' => AppStatus.success('Resolved'),
    'in_progress' => AppStatus.info('In Progress'),
    _ => AppStatus.warning('Open'),
  };

  Future<void> _handleAction(String action, SiteObservation o) async {
    if (action == 'edit') return _openForm(observation: o);
    if (action == 'resolved') {
      await _store.updateObservation(o.copyWith(resolutionStatus: 'resolved'));
      return;
    }
    if (action == 'delete') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete observation?'),
          content: Text('Delete "${o.title}"? This cannot be undone.'),
          actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete'))],
        ),
      );
      if (ok == true) await _store.deleteObservation(o.id);
    }
  }

  Future<void> _openForm({SiteObservation? observation}) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ObservationFormScreen(observation: observation, initialProjectId: widget.initialProjectId ?? (_projectFilter == 'all' ? null : _projectFilter))));
  }

  static String _fmtDateTime(DateTime d) {
    final date = '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final time = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return '$date $time';
  }
}