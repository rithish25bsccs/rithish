import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/enums/project_status.dart';
import '../../../state/app_store.dart';
import 'project_detail_screen.dart';
import 'project_form_screen.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  ProjectStatus? _statusFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final filtered = _filtered(store.projects);

        return ListView(
          children: [
            AppSectionHeader(
              title: 'Construction projects',
              subtitle: 'Manage sites, locations and project status.',
              trailing: AppButton(
                label: 'New Project',
                icon: Icons.add,
                onPressed: () => _openForm(context),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: ResponsiveBuilder(
                compact: (context) => Column(
                  children: [
                    _buildSearchField(),
                    const SizedBox(height: AppSpacing.md),
                    _buildStatusFilter(),
                  ],
                ),
                medium: (context) => Row(
                  children: [
                    Expanded(child: _buildSearchField()),
                    const SizedBox(width: AppSpacing.md),
                    SizedBox(width: 220, child: _buildStatusFilter()),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildBody(context, store, filtered),
          ],
        );
      },
    );
  }

  Widget _buildSearchField() {
    return AppTextField(
      controller: _searchController,
      hint: 'Search by project, client, location or supervisor',
      prefixIcon: Icons.search,
      onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
      suffixIcon: _query.isEmpty
          ? null
          : IconButton(
              onPressed: () {
                _searchController.clear();
                setState(() => _query = '');
              },
              icon: const Icon(Icons.close),
              tooltip: 'Clear search',
            ),
    );
  }

  Widget _buildStatusFilter() {
    return AppDropdownField<ProjectStatus?>(
      value: _statusFilter,
      label: 'Status',
      prefixIcon: Icons.filter_list,
      items: [
        const DropdownMenuItem<ProjectStatus?>(value: null, child: Text('All statuses')),
        for (final status in ProjectStatus.values)
          DropdownMenuItem<ProjectStatus?>(value: status, child: Text(status.label)),
      ],
      onChanged: (value) => setState(() => _statusFilter = value),
    );
  }

  Widget _buildBody(BuildContext context, AppStore store, List<Project> projects) {
    if (store.isLoading && !store.initialized) {
      return const Center(child: CircularProgressIndicator());
    }

    if (store.error != null && store.projects.isEmpty) {
      return Center(
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(store.error!, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              AppButton(label: 'Retry', onPressed: store.loadProjects),
            ],
          ),
        ),
      );
    }

    if (projects.isEmpty) {
      final hasFilters = _query.isNotEmpty || _statusFilter != null;
      return AppCard(
        child: AppEmptyState(
          icon: Icons.apartment_outlined,
          title: hasFilters ? 'No matching projects' : 'No projects yet',
          message: hasFilters
              ? 'Try a different search term or status filter.'
              : 'Create your first project to start tracking daily site progress.',
          actionLabel: hasFilters ? null : 'Create Project',
          onAction: hasFilters ? null : () => _openForm(context),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < projects.length; i++) ...[
          _ProjectCard(
            project: projects[i],
            onTap: () => _openDetail(context, projects[i]),
            onEdit: () => _openForm(context, project: projects[i]),
            onDelete: () => _confirmDelete(context, projects[i]),
          ),
          if (i < projects.length - 1) const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }

  List<Project> _filtered(List<Project> projects) {
    return projects.where((p) {
      final matchesStatus = _statusFilter == null || p.status == _statusFilter;
      final haystack = '${p.name} ${p.location} ${p.clientName} ${p.siteSupervisor}'.toLowerCase();
      final matchesQuery = _query.isEmpty || haystack.contains(_query);
      return matchesStatus && matchesQuery;
    }).toList();
  }

  Future<void> _openForm(BuildContext context, {Project? project}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProjectFormScreen(project: project)),
    );
  }

  Future<void> _openDetail(BuildContext context, Project project) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProjectDetailScreen(projectId: project.id)),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Project project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text('Delete "${project.name}"? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await AppStore.instance.deleteProject(project.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Project "${project.name}" deleted.')),
        );
      }
    }
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Project project;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = _status(project.status);

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: AppSpacing.borderRadiusMd,
                ),
                child: Icon(Icons.apartment_rounded, color: scheme.primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(project.name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(project.location, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppStatusBadge(status: status),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: [
              _meta(context, Icons.person_outline, project.clientName),
              _meta(context, Icons.engineering_outlined, project.siteSupervisor),
              _meta(context, Icons.event_outlined, 'Start: ${_fmt(project.startDate)}'),
              _meta(context, Icons.flag_outlined, 'Due: ${_fmt(project.expectedCompletionDate)}'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(onPressed: onTap, icon: const Icon(Icons.visibility_outlined, size: 18), label: const Text('View')),
              TextButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('Edit')),
              TextButton.icon(
                onPressed: onDelete,
                icon: Icon(Icons.delete_outline, size: 18, color: scheme.error),
                label: Text('Delete', style: TextStyle(color: scheme.error)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _meta(BuildContext context, IconData icon, String value) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xs),
        Text(value, style: theme.textTheme.bodySmall),
      ],
    );
  }

  static AppStatus _status(ProjectStatus status) {
    return switch (status) {
      ProjectStatus.planned => AppStatus.info('Planned'),
      ProjectStatus.active => AppStatus.success('Active'),
      ProjectStatus.onHold => AppStatus.warning('On Hold'),
      ProjectStatus.completed => AppStatus.primary('Completed'),
    };
  }

  static String _fmt(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}
