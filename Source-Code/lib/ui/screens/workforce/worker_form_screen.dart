import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/worker.dart';
import '../../../domain/entities/project.dart';
import '../../../state/app_store.dart';

class WorkerFormScreen extends StatefulWidget {
  const WorkerFormScreen({super.key, this.worker});

  final Worker? worker;
  bool get isEditing => worker != null;

  @override
  State<WorkerFormScreen> createState() => _WorkerFormScreenState();
}

class _WorkerFormScreenState extends State<WorkerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _store = AppStore.instance;
  late final TextEditingController _workerIdController;
  late final TextEditingController _nameController;
  late final TextEditingController _contactController;
  late final TextEditingController _roleOtherController;
  String? _role;
  String? _assignedProjectId;
  late String _employmentStatus;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final w = widget.worker;
    _workerIdController = TextEditingController(text: w?.workerId ?? _suggestWorkerId());
    _nameController = TextEditingController(text: w?.fullName ?? '');
    _contactController = TextEditingController(text: w?.contactNumber ?? '');
    final role = w?.jobRole ?? '';
    _role = kConstructionRoles.contains(role) ? role : (role.isEmpty ? null : 'Other');
    _roleOtherController = TextEditingController(text: (_role == 'Other') ? role : '');
    _assignedProjectId = w?.assignedProjectId;
    _employmentStatus = w?.employmentStatus ?? 'active';
  }

  @override
  void dispose() {
    _workerIdController.dispose();
    _nameController.dispose();
    _contactController.dispose();
    _roleOtherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projects = _store.projects;
    final roleItems = <String>[...kConstructionRoles, 'Other'];
    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit worker' : 'Register worker')),
      body: SingleChildScrollView(
        padding: ResponsiveLayout.pagePadding(context),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Form(
              key: _formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(
                  widget.isEditing ? 'Update worker details and project assignment.' : 'Add a worker to the local workforce register.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Column(children: [
                    ResponsiveBuilder(
                      compact: (context) => Column(children: [
                        _workerIdField(),
                        const SizedBox(height: AppSpacing.md),
                        _nameField(),
                      ]),
                      medium: (context) => Row(children: [
                        Expanded(child: _workerIdField()),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: _nameField()),
                      ]),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ResponsiveBuilder(
                      compact: (context) => Column(children: [
                        _roleField(roleItems),
                        const SizedBox(height: AppSpacing.md),
                        _contactField(),
                      ]),
                      medium: (context) => Row(children: [
                        Expanded(child: _roleField(roleItems)),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: _contactField()),
                      ]),
                    ),
                    if (_role == 'Other') ...[
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _roleOtherController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Specify role / trade', prefixIcon: Icon(Icons.badge_outlined)),
                        validator: (v) {
                          if (_role != 'Other') return null;
                          if (v == null || v.trim().isEmpty) return 'Please specify the role or trade.';
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    ResponsiveBuilder(
                      compact: (context) => Column(children: [
                        _projectField(projects),
                        const SizedBox(height: AppSpacing.md),
                        _statusField(),
                      ]),
                      medium: (context) => Row(children: [
                        Expanded(child: _projectField(projects)),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: _statusField()),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(children: [
                  Expanded(child: OutlinedButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel'))),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppButton(
                      label: widget.isEditing ? 'Save changes' : 'Register worker',
                      icon: Icons.save_outlined,
                      isLoading: _saving,
                      onPressed: _saving ? null : _save,
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _workerIdField() {
    return TextFormField(
      controller: _workerIdController,
      textCapitalization: TextCapitalization.characters,
      decoration: const InputDecoration(labelText: 'Worker ID', hintText: 'e.g. WRK-001', prefixIcon: Icon(Icons.badge)),
      validator: (v) {
        final value = (v ?? '').trim();
        if (value.isEmpty) return 'Worker ID is required.';
        final duplicate = _store.workers.any((w) => w.workerId.toLowerCase() == value.toLowerCase() && w.id != widget.worker?.id);
        if (duplicate) return 'This Worker ID is already used.';
        return null;
      },
    );
  }

  Widget _nameField() {
    return TextFormField(
      controller: _nameController,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
      validator: (v) => (v == null || v.trim().length < 2) ? 'Enter the worker\'s full name.' : null,
    );
  }

  Widget _contactField() {
    return TextFormField(
      controller: _contactController,
      keyboardType: TextInputType.phone,
      decoration: const InputDecoration(labelText: 'Contact number', prefixIcon: Icon(Icons.phone_outlined)),
      validator: (v) {
        final value = (v ?? '').trim();
        if (value.isEmpty) return 'Contact number is required.';
        final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
        if (digits.length < 7) return 'Enter a valid contact number.';
        return null;
      },
    );
  }

  Widget _roleField(List<String> roleItems) {
    return DropdownButtonFormField<String>(
      value: _role,
      decoration: const InputDecoration(labelText: 'Job role / trade', prefixIcon: Icon(Icons.handyman_outlined)),
      items: roleItems.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
      onChanged: (v) => setState(() => _role = v),
      validator: (v) => (v == null || v.isEmpty) ? 'Select a job role or trade.' : null,
    );
  }

  Widget _projectField(List<Project> projects) {
    return DropdownButtonFormField<String?>(
      value: _assignedProjectId,
      decoration: const InputDecoration(labelText: 'Assigned project', prefixIcon: Icon(Icons.apartment_outlined)),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('Unassigned')),
        ...projects.map((p) => DropdownMenuItem<String?>(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))),
      ],
      onChanged: (v) => setState(() => _assignedProjectId = v),
    );
  }

  Widget _statusField() {
    return DropdownButtonFormField<String>(
      value: _employmentStatus,
      decoration: const InputDecoration(labelText: 'Employment status', prefixIcon: Icon(Icons.verified_user_outlined)),
      items: const [
        DropdownMenuItem(value: 'active', child: Text('Active')),
        DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
        DropdownMenuItem(value: 'on_leave', child: Text('On leave')),
      ],
      onChanged: (v) => setState(() => _employmentStatus = v ?? 'active'),
    );
  }

  String _suggestWorkerId() {
    final n = _store.workers.length + 1;
    return 'WRK-${n.toString().padLeft(3, '0')}';
  }

  Future<void> _save() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    final role = _role == 'Other' ? _roleOtherController.text.trim() : (_role ?? '');
    final worker = Worker(
      id: widget.worker?.id ?? 'wrk_${now.microsecondsSinceEpoch}',
      workerId: _workerIdController.text.trim(),
      fullName: _nameController.text.trim(),
      jobRole: role,
      contactNumber: _contactController.text.trim(),
      assignedProjectId: _assignedProjectId,
      employmentStatus: _employmentStatus,
      createdAt: widget.worker?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      if (widget.isEditing) {
        await _store.updateWorker(worker);
      } else {
        await _store.addWorker(worker);
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.isEditing ? 'Worker updated.' : 'Worker registered.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save worker. Please try again.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}