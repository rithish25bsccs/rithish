import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/daily_report.dart';
import '../../../domain/entities/material_usage.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/site_observation.dart';
import '../../../domain/entities/site_photo.dart';
import '../../../domain/enums/project_status.dart';
import '../../../state/app_store.dart';
import 'project_form_screen.dart';

class ProjectDetailScreen extends StatefulWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final String projectId;

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  late Future<ProjectOverviewData> _overviewFuture;

  @override
  void initState() {
    super.initState();
    _overviewFuture = AppStore.instance.loadProjectOverview(widget.projectId);
  }

  void _reload() {
    setState(() {
      _overviewFuture = AppStore.instance.loadProjectOverview(widget.projectId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppStore.instance,
      builder: (context, _) {
        final project = AppStore.instance.getProjectById(widget.projectId);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Project Overview'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
              ),
              if (project != null)
                IconButton(
                  tooltip: 'Edit project',
                  onPressed: () => _edit(context, project),
                  icon: const Icon(Icons.edit_outlined),
                ),
              if (project != null)
                IconButton(
                  tooltip: 'Delete project',
                  onPressed: () => _delete(context, project),
                  icon: const Icon(Icons.delete_outline),
                ),
              const SizedBox(width: AppSpacing.sm),
            ],
          ),
          body: project == null
              ? const ResponsiveContent(
                  child: AppEmptyState(
                    icon: Icons.search_off_outlined,
                    title: 'Project not found',
                    message: 'The selected project could not be found in local storage.',
                  ),
                )
              : FutureBuilder<ProjectOverviewData>(
                  future: _overviewFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return ResponsiveContent(
                        child: AppCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Could not load project overview.'),
                              const SizedBox(height: AppSpacing.md),
                              AppButton(label: 'Retry', onPressed: _reload),
                            ],
                          ),
                        ),
                      );
                    }

                    final data = snapshot.data ??
                        const ProjectOverviewData(
                          activities: [],
                          workforceEntries: [],
                          materialUsage: [],
                          photos: [],
                          reports: [],
                        );

                    return ResponsiveContent(
                      child: ListView(
                        children: [
                          _buildHeader(context, project),
                          const SizedBox(height: AppSpacing.lg),
                          _buildInfoGrid(context, project),
                          const SizedBox(height: AppSpacing.lg),
                          _buildProgressSection(context, data),
                          const SizedBox(height: AppSpacing.lg),
                          _buildStatsGrid(context, data),
                          const SizedBox(height: AppSpacing.lg),
                          ResponsiveBuilder(
                            compact: (context) => Column(
                              children: [
                                _buildWorkforceSummary(context, data),
                                const SizedBox(height: AppSpacing.lg),
                                _buildMaterialSummary(context, data),
                              ],
                            ),
                            medium: (context) => Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: _buildWorkforceSummary(context, data)),
                                const SizedBox(width: AppSpacing.lg),
                                Expanded(child: _buildMaterialSummary(context, data)),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildRecentObservations(context, data.observations),
                          const SizedBox(height: AppSpacing.lg),
                          _buildRecentPhotos(context, data.photos),
                          const SizedBox(height: AppSpacing.lg),
                          _buildRecentReports(context, data.reports),
                          const SizedBox(height: AppSpacing.xl),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, Project project) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: AppSpacing.borderRadiusLg,
            ),
            child: Icon(Icons.apartment_rounded, color: scheme.primary, size: 28),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(project.name, style: theme.textTheme.headlineSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  project.location,
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppStatusBadge(status: _status(project.status)),
                    AppStatusBadge(status: AppStatus.neutral('Client: ${project.clientName}')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoGrid(BuildContext context, Project project) {
    final theme = Theme.of(context);
    final items = [
      _InfoItem(Icons.business_outlined, 'Client', project.clientName),
      _InfoItem(Icons.person_outline, 'Site supervisor', project.siteSupervisor),
      _InfoItem(Icons.event_available_outlined, 'Start date', _fmtDate(project.startDate)),
      _InfoItem(Icons.event_outlined, 'Expected completion', _fmtDate(project.expectedCompletionDate)),
      _InfoItem(Icons.timeline_outlined, 'Duration', _durationLabel(project.startDate, project.expectedCompletionDate)),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionHeader(
            title: 'Project information',
            subtitle: 'Details from the selected project record.',
          ),
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = ResponsiveLayout.gridColumns(context, compact: 1, medium: 2, expanded: 3);
              final spacing = AppSpacing.lg;
              final width = (constraints.maxWidth - (spacing * (columns - 1))) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final item in items)
                    SizedBox(
                      width: width,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(item.icon, size: AppSpacing.iconSizeLg, color: theme.colorScheme.primary),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                                const SizedBox(height: 2),
                                Text(item.value, style: theme.textTheme.bodyMedium),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          if (project.description.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text('Description', style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: AppSpacing.xs),
            Text(project.description.trim(), style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressSection(BuildContext context, ProjectOverviewData data) {
    final theme = Theme.of(context);
    final progress = (data.overallProgressPercent / 100).clamp(0.0, 1.0);
    final totalTasks = data.activities.length;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionHeader(
            title: 'Task progress',
            subtitle: 'Calculated as the average completion percentage of stored tasks.',
          ),
          const SizedBox(height: AppSpacing.lg),
          AppProgressBar(
            label: 'Overall completion (${data.overallProgressPercent.round()}%)',
            value: progress,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            totalTasks == 0
                ? 'No tasks recorded for this project yet.'
                : '$totalTasks task${totalTasks == 1 ? '' : 's'}: ${data.completedActivities} completed, '
                    '${data.pendingActivities} pending, ${data.delayedActivities} delayed.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(BuildContext context, ProjectOverviewData data) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = ResponsiveLayout.gridColumns(context, compact: 2, medium: 2, expanded: 4);
        final spacing = AppSpacing.md;
        final width = (constraints.maxWidth - (spacing * (columns - 1))) / columns;
        final items = [
          _MetricData('Completed activities', '${data.completedActivities}', Icons.check_circle_outline, AppColors.success),
          _MetricData('Pending activities', '${data.pendingActivities}', Icons.pending_actions_outlined, AppColors.warning),
          _MetricData('Delayed activities', '${data.delayedActivities}', Icons.warning_amber_rounded, AppColors.error),
          _MetricData('Overall progress', '${data.overallProgressPercent.round()}%', Icons.trending_up, AppColors.info),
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
                  color: item.color,
                  subtitle: 'From stored records',
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildWorkforceSummary(BuildContext context, ProjectOverviewData data) {
    final theme = Theme.of(context);
    final present = data.totalPresent;
    final absent = data.totalAbsent;
    final total = data.totalWorkforce;
    final presentPct = total == 0 ? 0.0 : present / total;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionHeader(
            title: 'Workforce summary',
            subtitle: 'Attendance totals from stored workforce entries.',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (data.workforceEntries.isEmpty)
            Text('No workforce records stored for this project yet.', style: theme.textTheme.bodySmall)
          else ...[
            AppProgressBar(
              label: 'Attendance rate',
              value: presentPct,
              color: AppColors.success,
            ),
            const SizedBox(height: AppSpacing.md),
            _summaryLine(context, 'Present', '$present', AppColors.success),
            const SizedBox(height: AppSpacing.xs),
            _summaryLine(context, 'Absent', '$absent', AppColors.error),
            const SizedBox(height: AppSpacing.xs),
            _summaryLine(context, 'Total recorded', '$total', theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.md),
            Text('${data.workforceEntries.length} workforce entr${data.workforceEntries.length == 1 ? 'y' : 'ies'} recorded.', style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  Widget _buildMaterialSummary(BuildContext context, ProjectOverviewData data) {
    final theme = Theme.of(context);
    final totals = data.materialTotals.values.toList()
      ..sort((a, b) => b.quantity.compareTo(a.quantity));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionHeader(
            title: 'Material usage summary',
            subtitle: 'Totals and daily consumption records stored for this project.',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (data.materialUsage.isEmpty)
            Text('No material usage records stored for this project yet.', style: theme.textTheme.bodySmall)
          else ...[
            for (final item in totals.take(6)) ...[
              _materialRow(context, item),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (totals.length > 6)
              Text('+ ${totals.length - 6} more material(s)', style: theme.textTheme.bodySmall),
            const SizedBox(height: AppSpacing.md),
            Text('Recent consumption records', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            for (final usage in data.materialUsage.take(5)) ...[
              _materialUsageRecordRow(context, usage),
              const SizedBox(height: AppSpacing.xs),
            ],
            const SizedBox(height: AppSpacing.xs),
            Text('${data.materialUsage.length} material ${data.materialUsage.length == 1 ? 'entry' : 'entries'} recorded.', style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  Widget _materialRow(BuildContext context, MaterialTotal item) {
    final theme = Theme.of(context);
    final qtyText = _formatQuantity(item.quantity);
    final unit = item.unit.trim().isEmpty ? '' : ' ${item.unit}';
    return Row(
      children: [
        Expanded(child: Text(item.name, style: theme.textTheme.bodyMedium)),
        const SizedBox(width: AppSpacing.md),
        Text('$qtyText$unit', style: theme.textTheme.titleSmall),
      ],
    );
  }


  Widget _materialUsageRecordRow(BuildContext context, MaterialUsage usage) {
    final theme = Theme.of(context);
    final date =
        '${usage.date.year.toString().padLeft(4, '0')}-${usage.date.month.toString().padLeft(2, '0')}-${usage.date.day.toString().padLeft(2, '0')}';
    final qty = _formatQuantity(usage.quantityUsed);
    final unit = usage.unit.trim().isEmpty ? '' : ' ${usage.unit}';
    final desc = usage.description.trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 92, child: Text(date, style: theme.textTheme.bodySmall)),
        Expanded(
          child: Text(
            desc.isEmpty ? usage.materialName : '${usage.materialName} - $desc',
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text('$qty$unit', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
  Widget _buildRecentObservations(BuildContext context, List<SiteObservation> observations) {
    final theme = Theme.of(context);
    final recent = observations.take(5).toList();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(
            title: 'Site observations & updates',
            subtitle: 'Delays, weather, safety, quality, equipment and general remarks for this project.',
            trailing: AppStatusBadge(status: AppStatus.neutral('${observations.length} total')),
          ),
          const SizedBox(height: AppSpacing.md),
          if (recent.isEmpty)
            Text('No site observations recorded for this project yet.', style: theme.textTheme.bodySmall)
          else
            for (final o in recent) _observationTile(context, o),
        ],
      ),
    );
  }

  Widget _observationTile(BuildContext context, SiteObservation o) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = switch (o.resolutionStatus) {
      'resolved' => AppStatus.success('Resolved'),
      'in_progress' => AppStatus.info('In Progress'),
      _ => AppStatus.warning('Open'),
    };
    final priority = switch (o.priority) {
      'critical' => AppStatus.error('Critical'),
      'high' => AppStatus.warning('High'),
      'low' => AppStatus.info('Low'),
      _ => AppStatus.neutral('Medium'),
    };
    final local = o.observedAt.toLocal();
    final dt = '${_fmtDate(local)} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: scheme.outlineVariant))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(o.title, style: theme.textTheme.titleSmall)),
          const SizedBox(width: AppSpacing.sm),
          AppStatusBadge(status: status, compact: true),
        ]),
        const SizedBox(height: AppSpacing.xs),
        Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
          AppStatusBadge(status: AppStatus.neutral(o.category), compact: true),
          AppStatusBadge(status: priority, compact: true),
          Text(dt, style: theme.textTheme.labelSmall),
        ]),
        const SizedBox(height: AppSpacing.xs),
        Text(o.description, style: theme.textTheme.bodySmall, maxLines: 3, overflow: TextOverflow.ellipsis),
      ]),
    );
  }

  Widget _buildRecentPhotos(BuildContext context, List<SitePhoto> photos) {
    final theme = Theme.of(context);
    final recent = photos.take(6).toList();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(
            title: 'Recent site photographs',
            subtitle: 'Photos stored for this project.',
            trailing: AppStatusBadge(status: AppStatus.neutral('${photos.length} total')),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (recent.isEmpty)
            Text('No site photographs stored for this project yet.', style: theme.textTheme.bodySmall)
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = ResponsiveLayout.gridColumns(context, compact: 2, medium: 3, expanded: 6);
                final width = (constraints.maxWidth - (AppSpacing.md * (columns - 1))) / columns;
                return Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final photo in recent)
                      SizedBox(width: width, child: _photoTile(context, photo)),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _photoTile(BuildContext context, SitePhoto photo) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: AppSpacing.borderRadiusMd,
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: _photoImage(photo, scheme),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          photo.caption.trim().isEmpty ? 'Site photo' : photo.caption,
          style: theme.textTheme.bodySmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(_fmtDate(photo.capturedAt), style: theme.textTheme.labelSmall),
      ],
    );
  }

  Widget _photoImage(SitePhoto photo, ColorScheme scheme) {
    final b64 = photo.imageBase64;
    if (b64 != null && b64.isNotEmpty) {
      try {
        return Image.memory(base64Decode(b64), fit: BoxFit.cover);
      } catch (_) {}
    }
    // Legacy/path fallback (e.g. http URL). Native file-path display is handled by future platform-specific code.
    final path = photo.filePath.trim();
    if (_hasPhotoPath(path) && (path.startsWith('http://') || path.startsWith('https://'))) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Center(child: Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant, size: 28)),
      );
    }
    return Center(child: Icon(Icons.photo_outlined, color: scheme.onSurfaceVariant, size: 28));
  }
  Widget _buildRecentReports(BuildContext context, List<DailyReport> reports) {
    final theme = Theme.of(context);
    final recent = reports.take(5).toList();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(
            title: 'Related daily reports',
            subtitle: 'Daily reports stored for this project.',
            trailing: AppStatusBadge(status: AppStatus.neutral('${reports.length} total')),
          ),
          const SizedBox(height: AppSpacing.md),
          if (recent.isEmpty)
            Text('No daily reports stored for this project yet.', style: theme.textTheme.bodySmall)
          else
            for (final report in recent) _reportTile(context, report),
        ],
      ),
    );
  }

  Widget _reportTile(BuildContext context, DailyReport report) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = report.status == 'final' ? AppStatus.success('Final') : AppStatus.warning('Draft');
    final summary = report.summary.trim().isEmpty ? 'No summary provided.' : report.summary.trim();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: AppSpacing.borderRadiusMd,
            ),
            child: Icon(Icons.description_outlined, color: scheme.primary, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily Report - ${_fmtDate(report.reportDate)}', style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(summary, style: theme.textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppStatusBadge(status: status, compact: true),
        ],
      ),
    );
  }

  Widget _summaryLine(BuildContext context, String label, String value, Color color) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
        Text(value, style: theme.textTheme.titleSmall),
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

  Future<void> _edit(BuildContext context, Project project) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProjectFormScreen(project: project)),
    );
    _reload();
  }

  Future<void> _delete(BuildContext context, Project project) async {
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
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Project "${project.name}" deleted.')));
      }
    }
  }

  static bool _hasPhotoPath(String path) => path.trim().isNotEmpty;

  static String _fmtDate(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
  }

  static String _durationLabel(DateTime start, DateTime end) {
    final days = end.difference(DateTime(start.year, start.month, start.day)).inDays;
    if (days < 0) return 'Invalid date range';
    if (days == 0) return 'Same day';
    if (days < 30) return '$days day${days == 1 ? '' : 's'}';
    final months = (days / 30).round();
    return '$months month${months == 1 ? '' : 's'} ($days days)';
  }

  static String _formatQuantity(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(2);
  }
}

class _InfoItem {
  const _InfoItem(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;
}

class _MetricData {
  const _MetricData(this.label, this.value, this.icon, this.color);
  final String label;
  final String value;
  final IconData icon;
  final Color color;
}
