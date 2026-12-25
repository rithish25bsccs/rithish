import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/enums/project_status.dart';
import '../../../state/app_store.dart';
import '../../../state/app_settings_controller.dart';

class ProjectFormScreen extends StatefulWidget {
  const ProjectFormScreen({super.key, this.project});

  final Project? project;

  bool get isEditing => project != null;

  @override
  State<ProjectFormScreen> createState() => _ProjectFormScreenState();
}

class _ProjectFormScreenState extends State<ProjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _clientController = TextEditingController();
  final _supervisorController = TextEditingController();
  final _descriptionController = TextEditingController();

  DateTime? _startDate;
  DateTime? _expectedCompletionDate;
  ProjectStatus _status = ProjectStatus.planned;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    if (p != null) {
      _nameController.text = p.name;
      _locationController.text = p.location;
      _clientController.text = p.clientName;
      _supervisorController.text = p.siteSupervisor;
      _descriptionController.text = p.description;
      _startDate = p.startDate;
      _expectedCompletionDate = p.expectedCompletionDate;
      _status = p.status;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _clientController.dispose();
    _supervisorController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEditing ? 'Edit Project' : 'Create Project';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ResponsiveContent(
          maxWidth: AppSpacing.maxFormWidth,
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                AppSectionHeader(
                  title: title,
                  subtitle: widget.isEditing
                      ? 'Update project information and save changes.'
                      : 'Enter project details to start tracking site progress.',
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Project information', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _nameController,
                        label: 'Project name *',
                        hint: 'e.g. Riverside Tower A',
                        prefixIcon: Icons.apartment_outlined,
                        textInputAction: TextInputAction.next,
                        validator: (v) => _required(v, 'Project name', min: 3),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _locationController,
                        label: 'Project location *',
                        hint: 'e.g. Chennai, Tamil Nadu',
                        prefixIcon: Icons.location_on_outlined,
                        textInputAction: TextInputAction.next,
                        validator: (v) => _required(v, 'Project location'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _clientController,
                        label: 'Client name *',
                        hint: 'e.g. ABC Constructions Pvt Ltd',
                        prefixIcon: Icons.business_outlined,
                        textInputAction: TextInputAction.next,
                        validator: (v) => _required(v, 'Client name'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _supervisorController,
                        label: 'Site supervisor *',
                        hint: 'e.g. R. Kumar',
                        prefixIcon: Icons.engineering_outlined,
                        textInputAction: TextInputAction.next,
                        validator: (v) => _required(v, 'Site supervisor'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ResponsiveBuilder(
                        compact: (context) => Column(
                          children: [
                            _dateField(
                              context,
                              label: 'Start date *',
                              value: _startDate,
                              onTap: () => _pickDate(isStart: true),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _dateField(
                              context,
                              label: 'Expected completion date *',
                              value: _expectedCompletionDate,
                              onTap: () => _pickDate(isStart: false),
                            ),
                          ],
                        ),
                        medium: (context) => Row(
                          children: [
                            Expanded(
                              child: _dateField(
                                context,
                                label: 'Start date *',
                                value: _startDate,
                                onTap: () => _pickDate(isStart: true),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _dateField(
                                context,
                                label: 'Expected completion date *',
                                value: _expectedCompletionDate,
                                onTap: () => _pickDate(isStart: false),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppDropdownField<ProjectStatus>(
                        value: _status,
                        label: 'Project status *',
                        prefixIcon: Icons.flag_outlined,
                        items: [
                          for (final status in ProjectStatus.values)
                            DropdownMenuItem<ProjectStatus>(
                              value: status,
                              child: Text(status.label),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _status = value);
                        },
                        validator: (value) => value == null ? 'Please select a project status.' : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _descriptionController,
                        label: 'Project description',
                        hint: 'Brief description of scope and site details',
                        prefixIcon: Icons.notes_outlined,
                        maxLines: 4,
                        minLines: 3,
                        textInputAction: TextInputAction.newline,
                        validator: (v) {
                          final value = (v ?? '').trim();
                          if (value.length > 500) return 'Description should be under 500 characters.';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Cancel',
                        variant: AppButtonVariant.outline,
                        onPressed: _saving ? null : () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppButton(
                        label: widget.isEditing ? 'Save Changes' : 'Create Project',
                        icon: Icons.save_outlined,
                        isLoading: _saving,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateField(BuildContext context, {required String label, required DateTime? value, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.borderRadiusMd,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today_outlined, size: AppSpacing.iconSize),
          suffixIcon: const Icon(Icons.arrow_drop_down),
          errorText: _dateErrorText(label),
        ),
        child: Text(
          value == null ? 'Select date' : _fmt(value),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: value == null ? Theme.of(context).colorScheme.onSurfaceVariant : null,
              ),
        ),
      ),
    );
  }

  String? _dateErrorText(String label) {
    // Show date validation only after save attempt.
    if (!_saving && !_autoValidate) return null;
    if (label.startsWith('Start date') && _startDate == null) return 'Start date is required.';
    if (label.startsWith('Expected completion') && _expectedCompletionDate == null) {
      return 'Expected completion date is required.';
    }
    if (label.startsWith('Expected completion') &&
        _startDate != null &&
        _expectedCompletionDate != null &&
        _expectedCompletionDate!.isBefore(DateTime(_startDate!.year, _startDate!.month, _startDate!.day))) {
      return 'Completion date cannot be before start date.';
    }
    return null;
  }

  bool _autoValidate = false;

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_startDate ?? DateTime.now())
        : (_expectedCompletionDate ?? _startDate ?? DateTime.now().add(const Duration(days: 30)));
    final first = DateTime(2000);
    final last = DateTime(2100);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) || initial.isAfter(last) ? DateTime.now() : initial,
      firstDate: first,
      lastDate: last,
      helpText: isStart ? 'Select start date' : 'Select expected completion date',
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = DateTime(picked.year, picked.month, picked.day);
        if (_expectedCompletionDate != null && _expectedCompletionDate!.isBefore(_startDate!)) {
          _expectedCompletionDate = _startDate;
        }
      } else {
        _expectedCompletionDate = DateTime(picked.year, picked.month, picked.day);
      }
    });
  }

  String? _required(String? value, String field, {int min = 2}) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return '$field is required.';
    if (v.length < min) return '$field must be at least $min characters.';
    return null;
  }

  Future<void> _save() async {
    setState(() => _autoValidate = true);
    final formValid = _formKey.currentState?.validate() ?? false;
    final datesValid = _startDate != null &&
        _expectedCompletionDate != null &&
        !_expectedCompletionDate!.isBefore(DateTime(_startDate!.year, _startDate!.month, _startDate!.day));
    if (!formValid || !datesValid) {
      setState(() {});
      return;
    }

    setState(() => _saving = true);
    final now = DateTime.now();
    final existing = widget.project;
    final project = Project(
      id: existing?.id ?? _generateId(),
      name: _nameController.text.trim(),
      location: _locationController.text.trim(),
      clientName: _clientController.text.trim(),
      siteSupervisor: _supervisorController.text.trim(),
      startDate: _startDate!,
      expectedCompletionDate: _expectedCompletionDate!,
      description: _descriptionController.text.trim(),
      status: _status,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      if (existing == null) {
        await AppStore.instance.addProject(project);
      } else {
        await AppStore.instance.updateProject(project);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(existing == null ? 'Project created.' : 'Project updated.')),
      );
      Navigator.of(context).pop(project);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save project. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _generateId() {
    final now = DateTime.now().microsecondsSinceEpoch;
    final rand = now.hashCode ^ DateTime.now().millisecondsSinceEpoch;
    return 'proj_${now}_$rand';
  }

  static String _fmt(DateTime d) => AppSettingsController.instance.formatDate(d);
}
