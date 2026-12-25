import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/daily_activity.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/site_observation.dart';
import '../../../state/app_store.dart';
import '../../../state/app_settings_controller.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final metrics = store.dashboardMetrics;
        final now = DateTime.now();
        final dateLabel = _formatDate(now);
        final activeProjects = store.projects.where((p) => p.status.name == 'active').toList();

        final projectProgress = activeProjects
            .map((p) => _ProjectProgress(
                  p.name,
                  store.projectProgressPercent(p.id) / 100,
                  p.status.name,
                ))
            .toList();

        return ListView(
          children: [
            _buildHeader(context, dateLabel),
            const SizedBox(height: AppSpacing.lg),
            _buildMetricGrid(context, metrics),
            const SizedBox(height: AppSpacing.lg),
            ResponsiveBuilder(
              compact: (context) => Column(children: [
                _buildOverallProgressCard(context, metrics, projectProgress),
                const SizedBox(height: AppSpacing.lg),
                _buildStatusChartCard(context, store.activities),
              ]),
              medium: (context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _buildOverallProgressCard(context, metrics, projectProgress)),
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: _buildStatusChartCard(context, store.activities)),
              ]),
            ),
            const SizedBox(height: AppSpacing.lg),
            ResponsiveBuilder(
              compact: (context) => Column(children: [
                _buildRecentUpdatesCard(context, metrics.recentUpdates, store.projects),
                const SizedBox(height: AppSpacing.lg),
                _buildPendingTasksCard(context, store.activities, store.projects),
              ]),
              medium: (context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _buildRecentUpdatesCard(context, metrics.recentUpdates, store.projects)),
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: _buildPendingTasksCard(context, store.activities, store.projects)),
              ]),
            ),

            const SizedBox(height: AppSpacing.lg),
            _buildRecentObservationsCard(context, store.recentObservations, store.projects),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, String dateLabel) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Site overview', style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.calendar_today_outlined, size: 16, color: scheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.sm),
            Text(dateLabel, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          ]),
        ]),
        AppStatusBadge(status: AppStatus.info('Live from local project records')),
      ],
    );
  }

  Widget _buildMetricGrid(BuildContext context, DashboardMetrics metrics) {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = ResponsiveLayout.gridColumns(context, compact: 2, medium: 3, expanded: 6);
      final spacing = AppSpacing.md;
      final width = (constraints.maxWidth - (spacing * (columns - 1))) / columns;
      final items = [
        _MetricData('Total active projects', '${metrics.totalActiveProjects}', Icons.apartment_outlined, AppStatusType.primary, 'active'),
        _MetricData("Today's completed", '${metrics.completedToday}', Icons.check_circle_outline, AppStatusType.success, 'tasks'),
        _MetricData('Pending tasks', '${metrics.pendingActivities}', Icons.pending_actions_outlined, AppStatusType.warning, 'not completed'),
        _MetricData('Delayed tasks', '${metrics.delayedActivities}', Icons.warning_amber_rounded, AppStatusType.error, 'need attention'),
        _MetricData('Overall progress', '${metrics.overallProgressPercent.round()}%', Icons.trending_up, AppStatusType.info, 'avg task completion'),
        _MetricData('Tracked tasks', '${AppStore.instance.activities.length}', Icons.assignment_outlined, AppStatusType.neutral, 'total records'),
      ];
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final item in items)
            SizedBox(
              width: width,
              child: AppMetricCard(
                label: item.label,
                value: item.value,
                icon: item.icon,
                color: _statusColor(context, item.type),
                subtitle: item.subtitle,
              ),
            ),
        ],
      );
    });
  }

  Widget _buildOverallProgressCard(BuildContext context, DashboardMetrics metrics, List<_ProjectProgress> projects) {
    final theme = Theme.of(context);
    final overall = (metrics.overallProgressPercent / 100).clamp(0.0, 1.0);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const AppSectionHeader(
          title: 'Overall project progress',
          subtitle: 'Calculated from task completion percentages (average of task % per project).',
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(children: [
          SizedBox(
            width: 96,
            height: 96,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox(width: 96, height: 96, child: CircularProgressIndicator(value: overall, strokeWidth: 10, backgroundColor: theme.colorScheme.surfaceContainerHighest)),
              Text('${metrics.overallProgressPercent.round()}%', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(width: AppSpacing.xl),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${metrics.totalActiveProjects} active project${metrics.totalActiveProjects == 1 ? '' : 's'}', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                projects.isEmpty
                    ? 'Add projects and tasks to see live progress.'
                    : 'Progress updates automatically when supervisors update task status and completion %.',
                style: theme.textTheme.bodySmall,
              ),
            ]),
          ),
        ]),
        const SizedBox(height: AppSpacing.xl),
        if (projects.isEmpty)
          Text('No active project progress yet.', style: theme.textTheme.bodySmall)
        else
          for (final project in projects.take(5)) ...[
            AppProgressBar(label: project.name, value: project.progress, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.md),
          ],
      ]),
    );
  }

  Widget _buildStatusChartCard(BuildContext context, List<DailyActivity> activities) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final counts = <String, int>{
      'Not started': activities.where((a) => a.status == 'not_started').length,
      'In progress': activities.where((a) => a.status == 'in_progress').length,
      'Completed': activities.where((a) => a.status == 'completed').length,
      'Delayed': activities.where((a) => a.status == 'delayed').length,
    };
    final maxValue = counts.values.fold<int>(0, (a, b) => a > b ? a : b);
    final colors = [scheme.outline, scheme.primary, AppColors.success, scheme.error];

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const AppSectionHeader(title: 'Task status overview', subtitle: 'Live counts from stored daily activities.'),
        const SizedBox(height: AppSpacing.xl),
        SizedBox(
          height: 220,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < counts.length; i++) ...[
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text('${counts.values.elementAt(i)}', style: theme.textTheme.labelSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: maxValue == 0 ? 0.05 : (counts.values.elementAt(i) / maxValue).clamp(0.05, 1.0),
                        child: Container(
                          width: 28,
                          decoration: BoxDecoration(color: colors[i], borderRadius: const BorderRadius.vertical(top: Radius.circular(6))),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(_shortLabel(counts.keys.elementAt(i)), style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
                ]),
              ),
            ],
          ]),
        ),
      ]),
    );
  }

  Widget _buildRecentUpdatesCard(BuildContext context, List<DailyActivity> updates, List<Project> projects) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const AppSectionHeader(title: 'Recent task updates', subtitle: 'Latest progress updates from stored activity records.'),
        const SizedBox(height: AppSpacing.lg),
        if (updates.isEmpty)
          Text('No task updates yet.', style: Theme.of(context).textTheme.bodySmall)
        else
          for (var i = 0; i < updates.length; i++)
            _timelineItem(context, updates[i], _projectName(projects, updates[i].projectId), isLast: i == updates.length - 1),
      ]),
    );
  }

  Widget _timelineItem(BuildContext context, DailyActivity activity, String projectName, {required bool isLast}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = _activityStatusColor(context, activity.status);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 20,
          child: Column(children: [
            Container(width: 10, height: 10, margin: const EdgeInsets.only(top: 4), decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            if (!isLast) Container(width: 2, height: 56, margin: const EdgeInsets.only(top: 4), color: scheme.outlineVariant),
          ]),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(activity.title, style: theme.textTheme.titleSmall)),
                const SizedBox(width: AppSpacing.sm),
                Text('${activity.completionPercent}%', style: theme.textTheme.labelMedium),
              ]),
              const SizedBox(height: AppSpacing.xxs),
              Text('$projectName - ${_formatDate(activity.date)}', style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _buildPendingTasksCard(BuildContext context, List<DailyActivity> activities, List<Project> projects) {
    final pending = activities.where((a) => a.isPending).take(6).toList();
    final theme = Theme.of(context);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppSectionHeader(
          title: 'Pending tasks',
          subtitle: 'Tasks not completed yet (includes delayed work).',
          trailing: AppStatusBadge(status: AppStatus.warning('${activities.where((a) => a.isPending).length} pending')),
        ),
        const SizedBox(height: AppSpacing.md),
        if (pending.isEmpty)
          Text('No pending tasks. Great progress!', style: theme.textTheme.bodySmall)
        else
          for (final task in pending)
            Container(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(task.title, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(_projectName(projects, task.projectId), style: theme.textTheme.bodySmall),
                  ]),
                ),
                const SizedBox(width: AppSpacing.sm),
                AppStatusBadge(status: _statusBadge(task.status), compact: true),
              ]),
            ),
      ]),
    );
  }

  Widget _buildRecentObservationsCard(BuildContext context, List<SiteObservation> observations, List<Project> projects) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppSectionHeader(
          title: 'Recent site observations',
          subtitle: 'Latest delays, weather, safety, quality and site updates.',
          trailing: AppStatusBadge(status: AppStatus.neutral('${observations.take(5).length} shown')),
        ),
        const SizedBox(height: AppSpacing.md),
        if (observations.isEmpty)
          Text('No site observations recorded yet.', style: theme.textTheme.bodySmall)
        else
          for (final o in observations.take(5))
            Container(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(o.title, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text('${_projectName(projects, o.projectId)} - ${o.category}', style: theme.textTheme.bodySmall),
                    const SizedBox(height: 2),
                    Text(_formatDateTime(o.observedAt), style: theme.textTheme.labelSmall),
                  ]),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  AppStatusBadge(status: _observationStatus(o.resolutionStatus), compact: true),
                  const SizedBox(height: 4),
                  Text(o.priority.isEmpty ? '' : (o.priority[0].toUpperCase() + o.priority.substring(1)), style: theme.textTheme.labelSmall),
                ]),
              ]),
            ),
      ]),
    );
  }

  static AppStatus _observationStatus(String status) => switch (status) {
        'resolved' => AppStatus.success('Resolved'),
        'in_progress' => AppStatus.info('In Progress'),
        _ => AppStatus.warning('Open'),
      };

  static String _formatDate(DateTime date) => AppSettingsController.instance.formatDate(date);

  static String _formatDateTime(DateTime date) {
    final local = date.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${_formatDate(local)} $hh:$mm';
  }

  static String _projectName(List<Project> projects, String projectId) {
    for (final p in projects) {
      if (p.id == projectId) return p.name;
    }
    return 'Unknown project';
  }

  static AppStatus _statusBadge(String status) => switch (status) {
        'completed' => AppStatus.success('Completed'),
        'in_progress' => AppStatus.info('In Progress'),
        'delayed' => AppStatus.error('Delayed'),
        _ => AppStatus.neutral('Not Started'),
      };

  static Color _activityStatusColor(BuildContext context, String status) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      'completed' => AppColors.success,
      'in_progress' => scheme.primary,
      'delayed' => scheme.error,
      _ => scheme.outline,
    };
  }

  static Color _statusColor(BuildContext context, AppStatusType type) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (type) {
      AppStatusType.success => isDark ? const Color(0xFF7DD3B0) : AppColors.success,
      AppStatusType.warning => isDark ? const Color(0xFFF2C76B) : const Color(0xFFB87400),
      AppStatusType.error => isDark ? const Color(0xFFF2A0A0) : AppColors.error,
      AppStatusType.info => isDark ? const Color(0xFF8FC3EA) : AppColors.info,
      AppStatusType.neutral => Theme.of(context).colorScheme.onSurfaceVariant,
      AppStatusType.primary => Theme.of(context).colorScheme.primary,
    };
  }

  static String _shortLabel(String label) => switch (label) {
        'Not started' => 'Not\nstarted',
        'In progress' => 'In\nprogress',
        'Completed' => 'Done',
        'Delayed' => 'Delayed',
        _ => label,
      };
}

class _MetricData {
  const _MetricData(this.label, this.value, this.icon, this.type, this.subtitle);
  final String label;
  final String value;
  final IconData icon;
  final AppStatusType type;
  final String subtitle;
}

class _ProjectProgress {
  const _ProjectProgress(this.name, this.progress, this.status);
  final String name;
  final double progress;
  final String status;
}