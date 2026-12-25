import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/app_notification.dart';
import '../../../domain/entities/daily_activity.dart';
import '../../../domain/entities/material_item.dart';
import '../../../state/app_store.dart';
import '../daily_activities/activity_form_screen.dart';
import '../materials/material_form_screen.dart';
import '../materials/materials_screen.dart';
import '../projects/project_detail_screen.dart';
import '../reports/daily_progress_report_preview_screen.dart';
import '../workforce/attendance_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _store = AppStore.instance;
  String _filter = 'all'; // all, unread

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _store.refreshNotifications());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(tooltip: 'Refresh', onPressed: () => _store.refreshNotifications(), icon: const Icon(Icons.refresh)),
          TextButton(onPressed: _store.unreadNotificationCount == 0 ? null : () => _store.markAllNotificationsRead(), child: const Text('Mark all read')),
          const SizedBox(width: 8),
        ],
      ),
      body: AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          final items = _store.notifications.where((n) => _filter == 'all' ? true : !n.isRead).toList();
          return ListView(
            padding: ResponsiveLayout.pagePadding(context),
            children: [
              const AppSectionHeader(
                title: 'Reminders & alerts',
                subtitle: 'Local reminders based on your project records. Tap an item to open the related record.',
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'all', label: Text('All')),
                      ButtonSegment(value: 'unread', label: Text('Unread')),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (s) => setState(() => _filter = s.first),
                  ),
                  const Spacer(),
                  if (_store.notificationsLoading) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                ]),
              ),
              const SizedBox(height: AppSpacing.md),
              if (items.isEmpty)
                AppCard(
                  child: AppEmptyState(
                    icon: Icons.notifications_none_outlined,
                    title: _filter == 'unread' ? 'No unread notifications' : 'No notifications',
                    message: _filter == 'unread'
                        ? 'You are all caught up.'
                        : 'When there are pending/delayed tasks, low stock, missing attendance, incomplete reports, or upcoming deadlines, reminders will appear here.',
                  ),
                )
              else
                ...items.map((n) => Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: _tile(context, n))),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Note: This notification center is in-app and local to your device. OS/system notifications are not scheduled unless platform notification setup is configured.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, AppNotificationItem n) {
    final theme = Theme.of(context);
    final color = switch (n.severity) { 'critical' => theme.colorScheme.error, 'warning' => Colors.orange.shade700, _ => theme.colorScheme.primary };
    final icon = switch (n.type) {
      'pending_activity' => Icons.pending_actions_outlined,
      'delayed_activity' => Icons.warning_amber_rounded,
      'low_stock' => Icons.inventory_2_outlined,
      'missing_attendance' => Icons.how_to_reg_outlined,
      'incomplete_report' => Icons.description_outlined,
      'project_deadline' => Icons.event_busy_outlined,
      _ => Icons.notifications_outlined,
    };
    return AppCard(
      child: InkWell(
        borderRadius: AppSpacing.borderRadiusLg,
        onTap: () => _open(n),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(backgroundColor: color.withOpacity(0.12), foregroundColor: color, child: Icon(icon)),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(n.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700))),
                if (!n.isRead) Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              ]),
              const SizedBox(height: 4),
              Text(n.message, style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _chip(context, _typeLabel(n.type)),
                if (n.projectId != null) _chip(context, _store.projectNameById(n.projectId!) ?? 'Project'),
                if (!n.isRead)
                  TextButton(onPressed: () => _store.markNotificationRead(n.id), child: const Text('Mark read')),
                TextButton(onPressed: () => _open(n), child: const Text('Open')),
              ]),
            ])),
          ]),
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, String label) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: theme.textTheme.labelSmall),
    );
  }

  Future<void> _open(AppNotificationItem n) async {
    await _store.markNotificationRead(n.id);
    if (!mounted) return;
    switch (n.routeKind) {
      case 'activity':
        final a = _store.activities.where((x) => x.id == n.activityId).cast<DailyActivity?>().firstWhere((x) => x != null, orElse: () => null);
        if (a == null) { _snack('Activity not found.'); return; }
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ActivityFormScreen(activity: a)));
        break;
      case 'material':
        final m = _store.materials.where((x) => x.id == n.materialId).cast<MaterialItem?>().firstWhere((x) => x != null, orElse: () => null);
        if (m != null) {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => MaterialFormScreen(material: m)));
        } else {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MaterialsScreen()));
          _snack('Opened materials inventory.');
        }
        break;
      case 'project':
        if (n.projectId == null) { _snack('Project not found.'); return; }
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProjectDetailScreen(projectId: n.projectId!)));
        break;
      case 'attendance':
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('Attendance')), body: const Padding(padding: EdgeInsets.all(16), child: AttendanceScreen()))));
        break;
      case 'report':
        final pid = n.reportProjectId ?? n.projectId;
        final date = n.reportDate ?? DateTime.now();
        if (pid == null) { _snack('Report not found.'); return; }
        // Open preview (will show empty/save prompt state if missing) or existing
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => DailyProgressReportPreviewScreen(projectId: pid, reportDate: date)));
        break;
      default:
        _snack('No linked screen for this notification.');
    }
    await _store.refreshNotifications();
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  static String _typeLabel(String t) => switch (t) {
        'pending_activity' => 'Pending activity',
        'delayed_activity' => 'Delayed task',
        'low_stock' => 'Low stock',
        'missing_attendance' => 'Attendance',
        'incomplete_report' => 'Daily report',
        'project_deadline' => 'Deadline',
        _ => 'Notification',
      };
}