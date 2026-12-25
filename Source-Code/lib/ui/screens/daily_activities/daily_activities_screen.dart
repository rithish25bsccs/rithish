import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/activity_progress_update.dart';
import '../../../domain/entities/daily_activity.dart';
import '../../../domain/entities/project.dart';
import '../../../state/app_store.dart';
import 'activity_form_screen.dart';
import 'activity_progress_update_dialog.dart';

class DailyActivitiesScreen extends StatefulWidget {
  const DailyActivitiesScreen({super.key});

  @override
  State<DailyActivitiesScreen> createState() => _DailyActivitiesScreenState();
}

class _DailyActivitiesScreenState extends State<DailyActivitiesScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _projectFilter;
  String? _statusFilter;
  String? _priorityFilter;

  static const _statusOptions = [
    ('not_started', 'Not started'),
    ('in_progress', 'In progress'),
    ('completed', 'Completed'),
    ('delayed', 'Delayed'),
  ];

  static const _priorityOptions = [
    ('low', 'Low'),
    ('medium', 'Medium'),
    ('high', 'High'),
  ];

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
        final projects = store.projects;
        final items = _filtered(store.activities, projects);

        return ListView(
          children: [
            AppSectionHeader(
              title: 'Daily activities',
              subtitle: 'Manage construction tasks, update progress, and track completion history.',
              trailing: AppButton(
                label: 'Add Activity',
                icon: Icons.add,
                onPressed: () => _openForm(context),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  AppTextField(
                    controller: _searchController,
                    hint: 'Search by task, description, project or assigned person',
                    prefixIcon: Icons.search,
                    onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ResponsiveBuilder(
                    compact: (context) => Column(children: [
                      _projectFilterField(projects),
                      const SizedBox(height: AppSpacing.md),
                      _statusFilterField(),
                      const SizedBox(height: AppSpacing.md),
                      _priorityFilterField(),
                    ]),
                    medium: (context) => Row(children: [
                      Expanded(child: _projectFilterField(projects)),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: _statusFilterField()),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: _priorityFilterField()),
                    ]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildBody(context, store, items, projects),
          ],
        );
      },
    );
  }

  Widget _projectFilterField(List<Project> projects) {
    return AppDropdownField<String?>(
      value: _projectFilter,
      label: 'Project',
      prefixIcon: Icons.apartment_outlined,
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('All projects')),
        for (final p in projects) DropdownMenuItem<String?>(value: p.id, child: Text(p.name)),
      ],
      onChanged: (v) => setState(() => _projectFilter = v),
    );
  }

  Widget _statusFilterField() {
    return AppDropdownField<String?>(
      value: _statusFilter,
      label: 'Status',
      prefixIcon: Icons.check_circle_outline,
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('All statuses')),
        for (final s in _statusOptions) DropdownMenuItem<String?>(value: s.$1, child: Text(s.$2)),
      ],
      onChanged: (v) => setState(() => _statusFilter = v),
    );
  }

  Widget _priorityFilterField() {
    return AppDropdownField<String?>(
      value: _priorityFilter,
      label: 'Priority',
      prefixIcon: Icons.flag_outlined,
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('All priorities')),
        for (final p in _priorityOptions) DropdownMenuItem<String?>(value: p.$1, child: Text(p.$2)),
      ],
      onChanged: (v) => setState(() => _priorityFilter = v),
    );
  }

  Widget _buildBody(BuildContext context, AppStore store, List<DailyActivity> items, List<Project> projects) {
    if (store.activitiesLoading && store.activities.isEmpty) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl), child: Center(child: CircularProgressIndicator()));
    }

    if (store.activitiesError != null && store.activities.isEmpty) {
      return AppCard(
        child: Column(children: [
          Text(store.activitiesError!, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          AppButton(label: 'Retry', onPressed: store.loadActivities),
        ]),
      );
    }

    if (items.isEmpty) {
      final hasFilters = _query.isNotEmpty || _projectFilter != null || _statusFilter != null || _priorityFilter != null;
      return AppCard(
        child: AppEmptyState(
          icon: Icons.assignment_outlined,
          title: hasFilters ? 'No matching activities' : 'No activities recorded',
          message: hasFilters
              ? 'Try changing the search or filters.'
              : 'Add daily construction activities and assign them to a project.',
          actionLabel: hasFilters ? null : 'Add Activity',
          onAction: hasFilters ? null : () => _openForm(context),
        ),
      );
    }

    return Column(
      children: [
        for (final activity in items) ...[
          _ActivityCard(
            activity: activity,
            projectName: _projectName(projects, activity.projectId),
            onEdit: () => _openForm(context, activity: activity),
            onDelete: () => _confirmDelete(context, activity),
            onUpdateProgress: () => _updateProgress(context, activity),
            onViewHistory: () => _showHistory(context, activity),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }

  List<DailyActivity> _filtered(List<DailyActivity> activities, List<Project> projects) {
    return activities.where((a) {
      if (_projectFilter != null && a.projectId != _projectFilter) return false;
      if (_statusFilter != null && a.status != _statusFilter) return false;
      if (_priorityFilter != null && a.priority != _priorityFilter) return false;
      if (_query.isEmpty) return true;
      final projectName = _projectName(projects, a.projectId).toLowerCase();
      final haystack = '${a.title} ${a.description} ${a.assignedPerson} $projectName'.toLowerCase();
      return haystack.contains(_query);
    }).toList();
  }

  String _projectName(List<Project> projects, String projectId) {
    for (final p in projects) {
      if (p.id == projectId) return p.name;
    }
    return 'Unknown project';
  }

  Future<void> _openForm(BuildContext context, {DailyActivity? activity}) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ActivityFormScreen(activity: activity)));
  }

  Future<void> _updateProgress(BuildContext context, DailyActivity activity) async {
    final updated = await ActivityProgressUpdateDialog.show(context, activity);
    if (updated == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Task progress updated.')));
    }
  }

  Future<void> _showHistory(BuildContext context, DailyActivity activity) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ProgressHistorySheet(activity: activity),
    );
  }

  Future<void> _confirmDelete(BuildContext context, DailyActivity activity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete activity?'),
        content: Text('Delete "${activity.title}"? This action cannot be undone.'),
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
      await AppStore.instance.deleteActivity(activity.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Activity "${activity.title}" deleted.')));
      }
    }
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.activity,
    required this.projectName,
    required this.onEdit,
    required this.onDelete,
    required this.onUpdateProgress,
    required this.onViewHistory,
  });

  final DailyActivity activity;
  final String projectName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onUpdateProgress;
  final VoidCallback onViewHistory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isPending = activity.isPending;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(activity.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(projectName, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  if (isPending) AppStatusBadge(status: AppStatus.warning('Pending'), compact: true),
                  AppStatusBadge(status: _priorityStatus(activity.priority), compact: true),
                  AppStatusBadge(status: _statusStatus(activity.status), compact: true),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(activity.description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          AppProgressBar(
            label: 'Task completion',
            value: (activity.completionPercent.clamp(0, 100)) / 100,
            color: _statusColor(context, activity.status),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: [
              _meta(context, Icons.person_outline, activity.assignedPerson),
              _meta(context, Icons.event_outlined, 'Planned: ${_fmtDate(activity.date)}'),
              _meta(context, Icons.flag_outlined, _priorityLabel(activity.priority)),
              if (activity.actualCompletionDate != null)
                _meta(context, Icons.event_available_outlined, 'Completed: ${_fmtDate(activity.actualCompletionDate!)}'),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              TextButton.icon(onPressed: onUpdateProgress, icon: const Icon(Icons.trending_up, size: 18), label: const Text('Update Progress')),
              TextButton.icon(onPressed: onViewHistory, icon: const Icon(Icons.history, size: 18), label: const Text('History')),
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

  static AppStatus _priorityStatus(String priority) {
    return switch (priority) {
      'high' => AppStatus.error('High'),
      'low' => AppStatus.info('Low'),
      _ => AppStatus.warning('Medium'),
    };
  }

  static AppStatus _statusStatus(String status) {
    return switch (status) {
      'completed' => AppStatus.success('Completed'),
      'in_progress' => AppStatus.info('In Progress'),
      'delayed' => AppStatus.error('Delayed'),
      _ => AppStatus.neutral('Not Started'),
    };
  }

  static Color _statusColor(BuildContext context, String status) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      'completed' => AppColors.success,
      'in_progress' => scheme.primary,
      'delayed' => scheme.error,
      _ => scheme.outline,
    };
  }

  static String _priorityLabel(String priority) => switch (priority) {
        'high' => 'High priority',
        'low' => 'Low priority',
        _ => 'Medium priority',
      };

  static String _fmtDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class _ProgressHistorySheet extends StatelessWidget {
  const _ProgressHistorySheet({required this.activity});
  final DailyActivity activity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Progress history', style: theme.textTheme.titleLarge),
                        const SizedBox(height: 2),
                        Text(activity.title, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: FutureBuilder<List<ActivityProgressUpdate>>(
                  future: AppStore.instance.getActivityProgressHistory(activity.id),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final items = snapshot.data ?? const [];
                    if (items.isEmpty) {
                      return const AppEmptyState(
                        icon: Icons.history,
                        title: 'No progress updates yet',
                        message: 'Progress changes will appear here when a supervisor updates this task.',
                      );
                    }
                    return ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 18,
                            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                            child: Text('${item.newPercent}%', style: theme.textTheme.labelSmall),
                          ),
                          title: Text('${_statusLabel(item.previousStatus)} ? ${_statusLabel(item.newStatus)}'),
                          subtitle: Text(
                            '${item.previousPercent}% to ${item.newPercent}% • ${item.note.isEmpty ? 'No note' : item.note}\n${_fmtDateTime(item.changedAt)}',
                          ),
                          isThreeLine: true,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _statusLabel(String status) => switch (status) {
        'completed' => 'Completed',
        'in_progress' => 'In progress',
        'delayed' => 'Delayed',
        _ => 'Not started',
      };

  static String _fmtDateTime(DateTime d) {
    final date = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '$date $hour:$minute $ampm';
  }
}