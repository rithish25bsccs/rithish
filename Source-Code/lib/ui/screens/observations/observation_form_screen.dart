import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/site_observation.dart';
import '../../../state/app_store.dart';

class ObservationFormScreen extends StatefulWidget {
  const ObservationFormScreen({super.key, this.observation, this.initialProjectId});

  final SiteObservation? observation;
  final String? initialProjectId;
  bool get isEditing => observation != null;

  @override
  State<ObservationFormScreen> createState() => _ObservationFormScreenState();
}

class _ObservationFormScreenState extends State<ObservationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _store = AppStore.instance;
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _projectId;
  DateTime _observedAt = DateTime.now();
  String _category = kObservationCategories.first;
  String _priority = 'medium';
  String _resolutionStatus = 'open';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final o = widget.observation;
    _titleController.text = o?.title ?? '';
    _descriptionController.text = o?.description ?? '';
    _projectId = o?.projectId ?? widget.initialProjectId;
    _observedAt = o?.observedAt ?? DateTime.now();
    _category = o?.category ?? kObservationCategories.first;
    _priority = o?.priority ?? 'medium';
    _resolutionStatus = o?.resolutionStatus ?? 'open';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projects = _store.projects;
    if (_projectId != null && projects.every((p) => p.id != _projectId) && projects.isNotEmpty) {
      // keep selected if still exists; otherwise allow
    } else if (_projectId == null && projects.isNotEmpty) {
      _projectId = projects.first.id;
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit observation' : 'Add site observation')),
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
                  widget.isEditing ? 'Update the site observation or issue details.' : 'Document site observations, delays, weather, safety, quality, equipment updates, or remarks.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Column(children: [
                    _projectField(projects),
                    const SizedBox(height: AppSpacing.md),
                    ResponsiveBuilder(
                      compact: (_) => Column(children: [_dateTimeField(context), const SizedBox(height: AppSpacing.md), _categoryField()]),
                      medium: (_) => Row(children: [Expanded(child: _dateTimeField(context)), const SizedBox(width: AppSpacing.md), Expanded(child: _categoryField())]),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Title', hintText: 'Short summary of the observation', prefixIcon: Icon(Icons.title_outlined)),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required.' : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _descriptionController,
                      minLines: 3,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Description', hintText: 'Details, impact, actions needed...', alignLabelWithHint: true),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Description is required.' : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ResponsiveBuilder(
                      compact: (_) => Column(children: [_priorityField(), const SizedBox(height: AppSpacing.md), _statusField()]),
                      medium: (_) => Row(children: [Expanded(child: _priorityField()), const SizedBox(width: AppSpacing.md), Expanded(child: _statusField())]),
                    ),
                  ]),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(children: [
                  Expanded(child: OutlinedButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel'))),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: AppButton(label: widget.isEditing ? 'Save changes' : 'Save observation', icon: Icons.save_outlined, isLoading: _saving, onPressed: _saving ? null : _save)),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _projectField(List<Project> projects) {
    return DropdownButtonFormField<String>(
      value: projects.any((p) => p.id == _projectId) ? _projectId : null,
      decoration: const InputDecoration(labelText: 'Project', prefixIcon: Icon(Icons.apartment_outlined)),
      items: projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _projectId = v),
      validator: (v) => (v == null || v.isEmpty) ? 'Select a project.' : null,
    );
  }

  Widget _dateTimeField(BuildContext context) {
    final label = '${_observedAt.year.toString().padLeft(4, '0')}-${_observedAt.month.toString().padLeft(2, '0')}-${_observedAt.day.toString().padLeft(2, '0')} ${_observedAt.hour.toString().padLeft(2, '0')}:${_observedAt.minute.toString().padLeft(2, '0')}';
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(context: context, initialDate: _observedAt, firstDate: DateTime(2020), lastDate: DateTime(2100));
        if (date == null) return;
        if (!mounted) return;
        final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_observedAt));
        if (time == null) return;
        setState(() => _observedAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
      },
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InputDecorator(
        decoration: const InputDecoration(labelText: 'Date and time', prefixIcon: Icon(Icons.event_outlined)),
        child: Text(label),
      ),
    );
  }

  Widget _categoryField() {
    return DropdownButtonFormField<String>(
      value: _category,
      decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_outlined)),
      items: kObservationCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
      onChanged: (v) => setState(() => _category = v ?? _category),
    );
  }

  Widget _priorityField() {
    return DropdownButtonFormField<String>(
      value: _priority,
      decoration: const InputDecoration(labelText: 'Priority', prefixIcon: Icon(Icons.flag_outlined)),
      items: const [
        DropdownMenuItem(value: 'low', child: Text('Low')),
        DropdownMenuItem(value: 'medium', child: Text('Medium')),
        DropdownMenuItem(value: 'high', child: Text('High')),
        DropdownMenuItem(value: 'critical', child: Text('Critical')),
      ],
      onChanged: (v) => setState(() => _priority = v ?? 'medium'),
    );
  }

  Widget _statusField() {
    return DropdownButtonFormField<String>(
      value: _resolutionStatus,
      decoration: const InputDecoration(labelText: 'Resolution status', prefixIcon: Icon(Icons.task_alt_outlined)),
      items: const [
        DropdownMenuItem(value: 'open', child: Text('Open')),
        DropdownMenuItem(value: 'in_progress', child: Text('In progress')),
        DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
      ],
      onChanged: (v) => setState(() => _resolutionStatus = v ?? 'open'),
    );
  }

  Future<void> _save() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid || _projectId == null) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    final obs = SiteObservation(
      id: widget.observation?.id ?? 'obs_${now.microsecondsSinceEpoch}',
      projectId: _projectId!,
      observedAt: _observedAt,
      category: _category,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      priority: _priority,
      resolutionStatus: _resolutionStatus,
      createdAt: widget.observation?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      if (widget.isEditing) {
        await _store.updateObservation(obs);
      } else {
        await _store.addObservation(obs);
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.isEditing ? 'Observation updated.' : 'Observation saved.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save observation.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}