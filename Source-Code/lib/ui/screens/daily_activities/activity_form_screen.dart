import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/daily_activity.dart';
import '../../../state/app_store.dart';

class ActivityFormScreen extends StatefulWidget {
  const ActivityFormScreen({super.key, this.activity});

  final DailyActivity? activity;
  bool get isEditing => activity != null;

  @override
  State<ActivityFormScreen> createState() => _ActivityFormScreenState();
}

class _ActivityFormScreenState extends State<ActivityFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _assignedPersonController = TextEditingController();

  String? _projectId;
  DateTime? _date;
  String _priority = 'medium';
  String _status = 'not_started';
  double _completionPercent = 0;
  DateTime? _actualCompletionDate;
  bool _saving = false;
  bool _submitted = false;

  static const _priorities = [
    ('low', 'Low'),
    ('medium', 'Medium'),
    ('high', 'High'),
  ];

  static const _statuses = [
    ('not_started', 'Not started'),
    ('in_progress', 'In progress'),
    ('completed', 'Completed'),
    ('delayed', 'Delayed'),
  ];

  @override
  void initState() {
    super.initState();
    final a = widget.activity;
    if (a != null) {
      _titleController.text = a.title;
      _descriptionController.text = a.description;
      _assignedPersonController.text = a.assignedPerson;
      _projectId = a.projectId;
      _date = a.date;
      _priority = a.priority;
      _status = a.status;
      _completionPercent = a.completionPercent.toDouble();
      _actualCompletionDate = a.actualCompletionDate;
    } else {
      _date = DateTime.now();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _assignedPersonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projects = AppStore.instance.projects;
    final title = widget.isEditing ? 'Edit Activity' : 'Add Daily Activity';
    final isCompleted = _status == 'completed';
    final isNotStarted = _status == 'not_started';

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
                  subtitle: 'Record daily construction work and track progress by project.',
                ),
                const SizedBox(height: AppSpacing.lg),
                if (projects.isEmpty)
                  AppCard(
                    child: Text(
                      'Create a project first, then assign daily activities to it.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                if (projects.isEmpty) const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppTextField(
                        controller: _titleController,
                        label: 'Task title *',
                        hint: 'e.g. Column formwork installation',
                        prefixIcon: Icons.assignment_outlined,
                        textInputAction: TextInputAction.next,
                        validator: (v) => _required(v, 'Task title', min: 3),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppDropdownField<String>(
                        value: _projectId,
                        label: 'Project *',
                        prefixIcon: Icons.apartment_outlined,
                        items: [
                          for (final p in projects)
                            DropdownMenuItem<String>(value: p.id, child: Text(p.name)),
                        ],
                        onChanged: (v) => setState(() => _projectId = v),
                        validator: (v) => v == null || v.isEmpty ? 'Please select a project.' : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _assignedPersonController,
                        label: 'Assigned person / team *',
                        hint: 'e.g. Mason Team A / Ravi Kumar',
                        prefixIcon: Icons.person_outline,
                        textInputAction: TextInputAction.next,
                        validator: (v) => _required(v, 'Assigned person or team'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: AppSpacing.borderRadiusMd,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Date *',
                            prefixIcon: const Icon(Icons.calendar_today_outlined, size: AppSpacing.iconSize),
                            errorText: _submitted && _date == null ? 'Date is required.' : null,
                          ),
                          child: Text(_date == null ? 'Select date' : _fmtDate(_date!)),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ResponsiveBuilder(
                        compact: (context) => Column(children: [_priorityField(), const SizedBox(height: AppSpacing.md), _statusField()]),
                        medium: (context) => Row(children: [Expanded(child: _priorityField()), const SizedBox(width: AppSpacing.md), Expanded(child: _statusField())]),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text('Task completion: ${_completionPercent.round()}%', style: Theme.of(context).textTheme.labelLarge),
                      Slider(
                        value: _completionPercent.clamp(0, 100),
                        min: 0,
                        max: 100,
                        divisions: 20,
                        label: '${_completionPercent.round()}%',
                        onChanged: (isCompleted || isNotStarted)
                            ? null
                            : (v) => setState(() => _completionPercent = v),
                      ),
                      Text(
                        isCompleted
                            ? 'Completed tasks are automatically set to 100%.'
                            : isNotStarted
                                ? 'Not started tasks are set to 0%.'
                                : 'Use this to record partial progress (e.g. 25%, 50%, 75%).',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (isCompleted) ...[
                        const SizedBox(height: AppSpacing.md),
                        InkWell(
                          onTap: _pickActualCompletionDate,
                          borderRadius: AppSpacing.borderRadiusMd,
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Actual completion date *',
                              prefixIcon: const Icon(Icons.event_available_outlined, size: AppSpacing.iconSize),
                              errorText: _submitted && _actualCompletionDate == null ? 'Actual completion date is required.' : null,
                            ),
                            child: Text(_actualCompletionDate == null ? 'Select date' : _fmtDate(_actualCompletionDate!)),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _descriptionController,
                        label: 'Description *',
                        hint: 'Describe the work to be done, location, and notes',
                        prefixIcon: Icons.notes_outlined,
                        maxLines: 4,
                        minLines: 3,
                        textInputAction: TextInputAction.newline,
                        validator: (v) => _required(v, 'Description', min: 5),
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
                        label: widget.isEditing ? 'Save Changes' : 'Add Activity',
                        icon: Icons.save_outlined,
                        isLoading: _saving,
                        onPressed: projects.isEmpty ? null : _save,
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

  Widget _priorityField() {
    return AppDropdownField<String>(
      value: _priority,
      label: 'Priority *',
      prefixIcon: Icons.flag_outlined,
      items: [for (final p in _priorities) DropdownMenuItem<String>(value: p.$1, child: Text(p.$2))],
      onChanged: (v) { if (v != null) setState(() => _priority = v); },
      validator: (v) => v == null || v.isEmpty ? 'Please select priority.' : null,
    );
  }

  Widget _statusField() {
    return AppDropdownField<String>(
      value: _status,
      label: 'Status *',
      prefixIcon: Icons.check_circle_outline,
      items: [for (final s in _statuses) DropdownMenuItem<String>(value: s.$1, child: Text(s.$2))],
      onChanged: (v) {
        if (v == null) return;
        setState(() {
          _status = v;
          if (_status == 'completed') {
            _completionPercent = 100;
            _actualCompletionDate ??= DateTime.now();
          } else if (_status == 'not_started') {
            _completionPercent = 0;
            _actualCompletionDate = null;
          } else {
            if (_completionPercent >= 100) _completionPercent = 50;
            _actualCompletionDate = null;
          }
        });
      },
      validator: (v) => v == null || v.isEmpty ? 'Please select status.' : null,
    );
  }

  Future<void> _pickDate() async {
    final initial = _date ?? DateTime.now();
    final picked = await showDatePicker(context: context, initialDate: initial, firstDate: DateTime(2000), lastDate: DateTime(2100), helpText: 'Select task date');
    if (picked == null) return;
    setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _pickActualCompletionDate() async {
    final initial = _actualCompletionDate ?? _date ?? DateTime.now();
    final picked = await showDatePicker(context: context, initialDate: initial, firstDate: DateTime(2000), lastDate: DateTime(2100), helpText: 'Select actual completion date');
    if (picked == null) return;
    setState(() => _actualCompletionDate = DateTime(picked.year, picked.month, picked.day));
  }

  String? _required(String? value, String field, {int min = 2}) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return '$field is required.';
    if (v.length < min) return '$field must be at least $min characters.';
    return null;
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final formValid = _formKey.currentState?.validate() ?? false;
    final dateValid = _date != null;
    final actualValid = _status != 'completed' || _actualCompletionDate != null;
    if (!formValid || !dateValid || !actualValid) {
      setState(() {});
      return;
    }

    setState(() => _saving = true);
    final now = DateTime.now();
    final existing = widget.activity;
    final activity = DailyActivity(
      id: existing?.id ?? _id(),
      projectId: _projectId!,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      assignedPerson: _assignedPersonController.text.trim(),
      date: _date!,
      priority: _priority,
      status: _status,
      completionPercent: _completionPercent.round(),
      actualCompletionDate: _status == 'completed' ? _actualCompletionDate : null,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      if (existing == null) {
        await AppStore.instance.addActivity(activity);
      } else {
        await AppStore.instance.updateActivity(activity);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(existing == null ? 'Activity added.' : 'Activity updated.')));
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save activity. Please try again.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _id() => 'act_${DateTime.now().microsecondsSinceEpoch}';
  static String _fmtDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}