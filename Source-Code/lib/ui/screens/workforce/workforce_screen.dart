import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/worker.dart';
import '../../../state/app_store.dart';
import 'attendance_screen.dart';
import 'attendance_stats_screen.dart';
import 'worker_detail_screen.dart';
import 'worker_form_screen.dart';

class WorkforceScreen extends StatefulWidget {
  const WorkforceScreen({super.key});

  @override
  State<WorkforceScreen> createState() => _WorkforceScreenState();
}

class _WorkforceScreenState extends State<WorkforceScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionHeader(
            title: 'Workforce',
            subtitle: 'Manage worker records and daily attendance by project.',
          ),
          const SizedBox(height: AppSpacing.md),
          Material(
            color: Colors.transparent,
            child: TabBar(
              isScrollable: true,
              tabs: const [
                Tab(text: 'Workers'),
                Tab(text: 'Daily Attendance'),
                Tab(text: 'Attendance Stats'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Expanded(
            child: TabBarView(
              children: [
                _WorkersTab(),
                AttendanceScreen(),
                AttendanceStatsScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkersTab extends StatefulWidget {
  const _WorkersTab();

  @override
  State<_WorkersTab> createState() => _WorkersTabState();
}

class _WorkersTabState extends State<_WorkersTab> {
  final _searchController = TextEditingController();
  final AppStore _store = AppStore.instance;
  String _query = '';
  String _roleFilter = 'all';
  String _statusFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final workers = _filtered(_store.workers);
        return ListView(
          children: [
            Row(
              children: [
                Expanded(child: Text('Worker register', style: Theme.of(context).textTheme.titleMedium)),
                FilledButton.icon(
                  onPressed: () => _openForm(context),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Register worker'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      labelText: 'Search workers',
                      hintText: 'Name, worker ID, contact or role',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ResponsiveBuilder(
                    compact: (context) => Column(children: [
                      _roleDropdown(),
                      const SizedBox(height: AppSpacing.sm),
                      _statusDropdown(),
                    ]),
                    medium: (context) => Row(children: [
                      Expanded(child: _roleDropdown()),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: _statusDropdown()),
                    ]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_store.workersLoading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_store.workersError != null)
              AppCard(
                child: AppEmptyState(
                  icon: Icons.error_outline,
                  title: 'Unable to load workers',
                  message: _store.workersError!,
                  actionLabel: 'Retry',
                  onAction: _store.loadWorkers,
                ),
              )
            else if (_store.workers.isEmpty)
              AppCard(
                child: AppEmptyState(
                  icon: Icons.groups_outlined,
                  title: 'No workers registered',
                  message: 'Register workers to track trades, assignments and workforce records locally.',
                  actionLabel: 'Register worker',
                  onAction: () => _openForm(context),
                ),
              )
            else if (workers.isEmpty)
              const AppCard(
                child: AppEmptyState(
                  icon: Icons.search_off,
                  title: 'No matching workers',
                  message: 'Try a different search term or filter.',
                ),
              )
            else
              ...workers.map((worker) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _WorkerCard(
                      worker: worker,
                      projectName: _store.projectNameById(worker.assignedProjectId),
                      onTap: () => _openDetail(context, worker),
                      onEdit: () => _openForm(context, worker: worker),
                      onDelete: () => _confirmDelete(context, worker),
                    ),
                  )),
          ],
        );
      },
    );
  }

  List<Worker> _filtered(List<Worker> items) {
    return items.where((w) {
      final matchesQuery = _query.isEmpty ||
          w.fullName.toLowerCase().contains(_query) ||
          w.workerId.toLowerCase().contains(_query) ||
          w.jobRole.toLowerCase().contains(_query) ||
          w.contactNumber.toLowerCase().contains(_query);
      final matchesRole = _roleFilter == 'all' || w.jobRole == _roleFilter;
      final matchesStatus = _statusFilter == 'all' || w.employmentStatus == _statusFilter;
      return matchesQuery && matchesRole && matchesStatus;
    }).toList();
  }

  Widget _roleDropdown() {
    final roles = {'all', ...kConstructionRoles, ..._store.workers.map((w) => w.jobRole).where((r) => r.trim().isNotEmpty)}.toList()
      ..sort((a, b) => a == 'all' ? -1 : b == 'all' ? 1 : a.compareTo(b));
    return DropdownButtonFormField<String>(
      value: roles.contains(_roleFilter) ? _roleFilter : 'all',
      decoration: const InputDecoration(labelText: 'Filter by trade / role'),
      items: roles.map((r) => DropdownMenuItem(value: r, child: Text(r == 'all' ? 'All roles' : r))).toList(),
      onChanged: (v) => setState(() => _roleFilter = v ?? 'all'),
    );
  }

  Widget _statusDropdown() {
    return DropdownButtonFormField<String>(
      value: _statusFilter,
      decoration: const InputDecoration(labelText: 'Employment status'),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('All statuses')),
        DropdownMenuItem(value: 'active', child: Text('Active')),
        DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
        DropdownMenuItem(value: 'on_leave', child: Text('On leave')),
      ],
      onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
    );
  }

  Future<void> _openForm(BuildContext context, {Worker? worker}) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => WorkerFormScreen(worker: worker)));
  }

  Future<void> _openDetail(BuildContext context, Worker worker) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => WorkerDetailScreen(workerId: worker.id)));
  }

  Future<void> _confirmDelete(BuildContext context, Worker worker) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete worker?'),
        content: Text('Delete "${worker.fullName}" (${worker.workerId})? This removes the local worker record.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    await _store.deleteWorker(worker.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Worker deleted.')));
  }
}

class _WorkerCard extends StatelessWidget {
  const _WorkerCard({required this.worker, required this.projectName, required this.onTap, required this.onEdit, required this.onDelete});
  final Worker worker;
  final String? projectName;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = switch (worker.employmentStatus) {
      'active' => AppColors.success,
      'on_leave' => AppColors.warning,
      _ => theme.colorScheme.outline,
    };
    final statusLabel = switch (worker.employmentStatus) {
      'active' => 'Active',
      'on_leave' => 'On leave',
      'inactive' => 'Inactive',
      _ => worker.employmentStatus,
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
              child: Text(_initials(worker.fullName), style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(worker.fullName, style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text('${worker.workerId} • ${worker.jobRole}', style: theme.textTheme.bodySmall),
            ])),
            AppStatusBadge.colored(label: statusLabel, color: statusColor, icon: Icons.circle, compact: true),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') onEdit();
                if (v == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ]),
          const SizedBox(height: AppSpacing.md),
          Wrap(spacing: AppSpacing.md, runSpacing: AppSpacing.xs, children: [
            _Info(icon: Icons.phone_outlined, label: worker.contactNumber.isEmpty ? 'No contact' : worker.contactNumber),
            _Info(icon: Icons.apartment_outlined, label: projectName ?? 'Unassigned'),
          ]),
        ]),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
      const SizedBox(width: 4),
      Flexible(child: Text(label, style: theme.textTheme.bodySmall)),
    ]);
  }
}