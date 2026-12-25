import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/daily_activity.dart';
import '../../../state/app_store.dart';

class ActivityProgressUpdateDialog extends StatefulWidget {
  const ActivityProgressUpdateDialog({super.key, required this.activity});

  final DailyActivity activity;

  static Future<bool?> show(BuildContext context, DailyActivity activity) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ActivityProgressUpdateDialog(activity: activity),
    );
  }

  @override
  State<ActivityProgressUpdateDialog> createState() => _ActivityProgressUpdateDialogState();
}

class _ActivityProgressUpdateDialogState extends State<ActivityProgressUpdateDialog> {
  late String _status;
  late double _percent;
  DateTime? _actualCompletionDate;
  final _noteController = TextEditingController();
  bool _saving = false;

  static const _statusOptions = [
    ('not_started', 'Not started'),
    ('in_progress', 'In progress'),
    ('completed', 'Completed'),
    ('delayed', 'Delayed'),
  ];

  @override
  void initState() {
    super.initState();
    _status = widget.activity.status;
    _percent = widget.activity.completionPercent.toDouble();
    _actualCompletionDate = widget.activity.actualCompletionDate;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCompleted = _status == 'completed';
    final isNotStarted = _status == 'not_started';

    return AlertDialog(
      title: const Text('Update Task Progress'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.activity.title, style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.lg),
              AppDropdownField<String>(
                value: _status,
                label: 'Status *',
                prefixIcon: Icons.flag_outlined,
                items: [
                  for (final s in _statusOptions)
                    DropdownMenuItem<String>(value: s.$1, child: Text(s.$2)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _status = value;
                    if (_status == 'completed') {
                      _percent = 100;
                      _actualCompletionDate ??= DateTime.now();
                    } else if (_status == 'not_started') {
                      _percent = 0;
                      _actualCompletionDate = null;
                    } else {
                      if (_percent >= 100) _percent = 75;
                      _actualCompletionDate = null;
                    }
                  });
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Completion percentage: ${_percent.round()}%', style: theme.textTheme.labelLarge),
              Slider(
                value: _percent.clamp(0, 100),
                min: 0,
                max: 100,
                divisions: 20,
                label: '${_percent.round()}%',
                onChanged: (isCompleted || isNotStarted)
                    ? null
                    : (value) => setState(() => _percent = value),
              ),
              Text(
                isCompleted
                    ? 'Completed tasks are set to 100%.'
                    : isNotStarted
                        ? 'Not started tasks are set to 0%.'
                        : 'Set a value between 0% and 99% for in-progress or delayed tasks.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              if (isCompleted)
                InkWell(
                  onTap: _pickActualDate,
                  borderRadius: AppSpacing.borderRadiusMd,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Actual completion date *',
                      prefixIcon: Icon(Icons.event_available_outlined, size: AppSpacing.iconSize),
                    ),
                    child: Text(
                      _actualCompletionDate == null ? 'Select date' : _fmtDate(_actualCompletionDate!),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              if (isCompleted) const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _noteController,
                label: 'Progress note (optional)',
                hint: 'e.g. Concrete poured, curing started',
                maxLines: 3,
                minLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Update'),
        ),
      ],
    );
  }

  Future<void> _pickActualDate() async {
    final initial = _actualCompletionDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Select actual completion date',
    );
    if (picked == null) return;
    setState(() => _actualCompletionDate = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _save() async {
    if (_status == 'completed' && _actualCompletionDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the actual completion date.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await AppStore.instance.updateActivityProgress(
        activityId: widget.activity.id,
        status: _status,
        completionPercent: _percent.round(),
        actualCompletionDate: _actualCompletionDate,
        note: _noteController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update task progress. Please try again.')),
      );
      setState(() => _saving = false);
    }
  }

  static String _fmtDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}