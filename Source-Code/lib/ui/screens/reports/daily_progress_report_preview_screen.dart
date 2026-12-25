import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/daily_report.dart';
import '../../../services/daily_report_pdf_service.dart';
import '../../../state/app_store.dart';
import 'daily_progress_report_form_screen.dart';

class DailyProgressReportPreviewScreen extends StatefulWidget {
  const DailyProgressReportPreviewScreen({super.key, required this.projectId, required this.reportDate});

  final String projectId;
  final DateTime reportDate;

  @override
  State<DailyProgressReportPreviewScreen> createState() => _DailyProgressReportPreviewScreenState();
}

class _DailyProgressReportPreviewScreenState extends State<DailyProgressReportPreviewScreen> {
  final _store = AppStore.instance;
  final _pdfService = const DailyReportPdfService();
  bool _loading = true;
  bool _exportingPdf = false;
  String? _error;
  DailyProgressReportData? _data;
  DailyReport? _report;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await _store.loadDailyProgressReportData(projectId: widget.projectId, date: widget.reportDate);
      final report = await _store.getDailyReportForProjectDate(projectId: widget.projectId, date: widget.reportDate);
      if (!mounted) return;
      setState(() { _data = data; _report = report; });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load report preview.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _isFinalized {
    final s = (_report?.status ?? 'draft').toLowerCase();
    return s == 'final' || s == 'finalized';
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final report = _report;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Report Preview'),
        actions: [
          IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh)),
          TextButton.icon(
            onPressed: (_loading || _exportingPdf || _data == null) ? null : _exportPdf,
            icon: _exportingPdf
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.picture_as_pdf_outlined),
            label: Text(_exportingPdf ? 'Generating...' : 'PDF'),
          ),
          if (report != null)
            TextButton.icon(
              onPressed: _isFinalized ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit'),
            ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ResponsiveContent(child: AppCard(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), const SizedBox(height: AppSpacing.md), AppButton(label: 'Retry', onPressed: _load)])))
              : data == null
                  ? const SizedBox.shrink()
                  : ListView(
                      padding: ResponsiveLayout.pagePadding(context),
                      children: [
                        _headerCard(context, data, report),
                        const SizedBox(height: AppSpacing.md),
                        _projectCard(context, data),
                        const SizedBox(height: AppSpacing.md),
                        _taskProgressCard(context, data),
                        const SizedBox(height: AppSpacing.md),
                        _attendanceCard(context, data),
                        const SizedBox(height: AppSpacing.md),
                        _materialsCard(context, data),
                        const SizedBox(height: AppSpacing.md),
                        _photosCard(context, data),
                        const SizedBox(height: AppSpacing.md),
                        _observationsCard(context, data),
                        const SizedBox(height: AppSpacing.md),
                        _remarksCard(context, data, report),
                        const SizedBox(height: AppSpacing.lg),
                        _actions(context, report),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                    ),
    );
  }

  Widget _headerCard(BuildContext context, DailyProgressReportData data, DailyReport? report) {
    final theme = Theme.of(context);
    final status = _isFinalized ? AppStatus.success('Finalized') : AppStatus.warning('Draft');
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Daily Progress Report', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text('${data.project.name}  •  ${_fmtDate(data.reportDate)}', style: theme.textTheme.bodyMedium),
          ])),
          AppStatusBadge(status: status),
        ]),
        const SizedBox(height: AppSpacing.sm),
        Text(
          report == null
              ? 'No saved report metadata found for this date yet. Save the report to store supervisor remarks/weather and finalize it.'
              : 'Review the complete report below before generating the PDF. ${_isFinalized ? 'This report is finalized.' : 'You can edit this report before finalization.'}',
          style: theme.textTheme.bodySmall,
        ),
      ]),
    );
  }

  Widget _projectCard(BuildContext context, DailyProgressReportData data) {
    final p = data.project;
    return _section(
      context,
      title: 'Project & supervisor details',
      subtitle: 'Project information for this report.',
      child: Column(children: [
        _row(context, 'Project', p.name),
        _row(context, 'Location', p.location),
        _row(context, 'Client', p.clientName),
        _row(context, 'Site supervisor', p.siteSupervisor),
        _row(context, 'Project status', p.status.label),
        _row(context, 'Report date', _fmtDate(data.reportDate)),
      ]),
    );
  }

  Widget _taskProgressCard(BuildContext context, DailyProgressReportData data) {
    final total = data.completedActivities.length + data.inProgressActivities.length + data.pendingOrDelayedActivities.length;
    final completedPct = total == 0 ? 0.0 : (data.completedActivities.length / total);
    return _section(
      context,
      title: 'Task progress',
      subtitle: 'Completed, in-progress, and pending/delayed tasks for the selected date (from stored activity records).',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppProgressBar(label: 'Completion ratio (by task count)', value: completedPct, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: AppSpacing.md),
        Wrap(spacing: AppSpacing.md, runSpacing: AppSpacing.sm, children: [
          _metric(context, 'Completed', '${data.completedActivities.length}', AppColors.success),
          _metric(context, 'In progress', '${data.inProgressActivities.length}', Theme.of(context).colorScheme.primary),
          _metric(context, 'Pending/Delayed', '${data.pendingOrDelayedActivities.length}', Theme.of(context).colorScheme.error),
          _metric(context, 'Total tasks', '$total', Theme.of(context).colorScheme.onSurfaceVariant),
        ]),
        const SizedBox(height: AppSpacing.md),
        _taskGroup(context, 'Completed activities', data.completedActivities, showPercent: true),
        _taskGroup(context, 'In-progress activities', data.inProgressActivities, showPercent: true),
        _taskGroup(context, 'Pending or delayed tasks', data.pendingOrDelayedActivities, showPercent: true),
        if (total == 0) Text('No activities recorded for this date.', style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }

  Widget _taskGroup(BuildContext context, String label, List items, {required bool showPercent}) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        for (final a in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('• '),
              Expanded(child: Text(a.title, style: theme.textTheme.bodySmall)),
              if (showPercent) Text('${a.completionPercent}%', style: theme.textTheme.labelSmall),
            ]),
          ),
      ]),
    );
  }

  Widget _attendanceCard(BuildContext context, DailyProgressReportData data) {
    final totalMarked = data.attendanceRecords.length;
    return _section(
      context,
      title: 'Workforce attendance summary',
      subtitle: 'Attendance captured for the selected project/date (from stored attendance records).',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: AppSpacing.md, runSpacing: AppSpacing.sm, children: [
          _metric(context, 'Present', '${data.presentCount}', AppColors.success),
          _metric(context, 'Absent', '${data.absentCount}', Theme.of(context).colorScheme.error),
          _metric(context, 'Half-day', '${data.halfDayCount}', AppColors.warning),
          _metric(context, 'Marked', '$totalMarked', Theme.of(context).colorScheme.primary),
        ]),
        const SizedBox(height: AppSpacing.sm),
        if (totalMarked == 0)
          Text('No attendance records for this date.', style: Theme.of(context).textTheme.bodySmall)
        else
          Text('Attendance summary is based on $totalMarked marked record(s) for this project/date.', style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }

  Widget _materialsCard(BuildContext context, DailyProgressReportData data) {
    return _section(
      context,
      title: 'Material consumption',
      subtitle: 'Materials consumed on the selected date (from stored material usage records).',
      child: data.materialUsage.isEmpty
          ? Text('No material consumption recorded for this date.', style: Theme.of(context).textTheme.bodySmall)
          : Column(children: [
              for (final m in data.materialUsage)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Text(m.materialName, style: Theme.of(context).textTheme.bodyMedium)),
                    const SizedBox(width: AppSpacing.md),
                    Text('${_fmtQty(m.quantityUsed)} ${m.unit}', style: Theme.of(context).textTheme.titleSmall),
                  ]),
                ),
            ]),
    );
  }

  Widget _photosCard(BuildContext context, DailyProgressReportData data) {
    final photos = data.photos;
    return _section(
      context,
      title: 'Site photographs',
      subtitle: 'Photos attached to this project/date (from stored photo records).',
      child: photos.isEmpty
          ? Text('No site photographs for this date.', style: Theme.of(context).textTheme.bodySmall)
          : Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final photo in photos)
                  Container(
                    width: 140,
                    decoration: BoxDecoration(border: Border.all(color: Theme.of(context).colorScheme.outlineVariant), borderRadius: BorderRadius.circular(AppSpacing.radiusSm)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusSm)),
                        child: SizedBox(width: 140, height: 100, child: _photoImage(photo)),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        child: Text(photo.caption.trim().isEmpty ? 'No description' : photo.caption.trim(), maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                      ),
                    ]),
                  ),
              ],
            ),
    );
  }

  Widget _photoImage(dynamic photo) {
    final b64 = photo.imageBase64;
    if (b64 != null && b64.toString().isNotEmpty) {
      try {
        return Image.memory(base64Decode(b64.toString()), fit: BoxFit.cover);
      } catch (_) {}
    }
    return Container(color: Colors.black12, child: const Center(child: Icon(Icons.photo_outlined)));
  }

  Widget _observationsCard(BuildContext context, DailyProgressReportData data) {
    final observations = data.observations;
    return _section(
      context,
      title: 'Site observations & weather conditions',
      subtitle: 'Observations recorded for this project/date (from stored observation records).',
      child: observations.isEmpty
          ? Text('No site observations recorded for this date.', style: Theme.of(context).textTheme.bodySmall)
          : Column(children: [
              for (final o in observations)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(o.title, style: Theme.of(context).textTheme.titleSmall)),
                      AppStatusBadge(status: _obsStatus(o.resolutionStatus), compact: true),
                    ]),
                    const SizedBox(height: 2),
                    Text('${o.category} ? ${o.priority} ? ${_fmtDateTime(o.observedAt)}', style: Theme.of(context).textTheme.bodySmall),
                    if (o.description.trim().isNotEmpty) ...[const SizedBox(height: 2), Text(o.description, style: Theme.of(context).textTheme.bodySmall)],
                  ]),
                ),
            ]),
    );
  }

  Widget _remarksCard(BuildContext context, DailyProgressReportData data, DailyReport? report) {
    final weather = report?.weatherCondition.trim().isNotEmpty == true
        ? report!.weatherCondition
        : (data.weatherObservations.isEmpty ? 'Not recorded' : data.weatherObservations.map((o) => o.title).join('; '));
    final summary = report?.summary.trim().isNotEmpty == true ? report!.summary : 'Not saved yet.';
    final remarks = report?.supervisorRemarks.trim().isNotEmpty == true ? report!.supervisorRemarks : 'Not saved yet.';
    final additional = report?.additionalUpdates.trim().isNotEmpty == true ? report!.additionalUpdates : 'None.';
    return _section(
      context,
      title: 'Weather, summary & supervisor remarks',
      subtitle: 'Manual report details saved by the supervisor.',
      child: Column(children: [
        _row(context, 'Weather conditions', weather),
        _row(context, 'Daily summary', summary),
        _row(context, 'Supervisor remarks', remarks),
        _row(context, 'Additional updates', additional),
      ]),
    );
  }

  Widget _actions(BuildContext context, DailyReport? report) {
    return AppCard(
      child: Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text('Review complete before generating PDF.', style: Theme.of(context).textTheme.bodyMedium),
        Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
          OutlinedButton.icon(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back), label: const Text('Back')),
          OutlinedButton.icon(
            onPressed: (_loading || _exportingPdf || _data == null) ? null : _exportPdf,
            icon: _exportingPdf
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.picture_as_pdf_outlined),
            label: Text(_exportingPdf ? 'Generating...' : 'Generate PDF'),
          ),
          if (report != null && !_isFinalized)
            OutlinedButton.icon(onPressed: _finalize, icon: const Icon(Icons.lock_outline), label: const Text('Mark as finalized')),
          if (!_isFinalized)
            FilledButton.icon(onPressed: _edit, icon: const Icon(Icons.edit_outlined), label: const Text('Edit report')),
          if (_isFinalized)
            FilledButton.icon(onPressed: null, icon: const Icon(Icons.check_circle_outline), label: const Text('Finalized')),
        ]),
      ]),
    );
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DailyProgressReportFormScreen(initialProjectId: widget.projectId, initialDate: widget.reportDate)),
    );
    if (mounted) await _load();
  }

  Future<void> _exportPdf() async {
    final data = _data;
    if (data == null) return;
    setState(() => _exportingPdf = true);
    try {
      await _pdfService.shareOrSave(data: data, report: _report);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not generate PDF on this device.')));
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  Future<void> _finalize() async {
    final report = _report;
    if (report == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Save the report before finalizing.')));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finalize report?'),
        content: const Text('Finalized reports are marked as complete for review/PDF generation. You should edit before finalization.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Finalize')),
        ],
      ),
    );
    if (ok != true) return;
    await _store.saveDailyProgressReport(
      existing: report,
      projectId: report.projectId,
      date: report.reportDate,
      weatherCondition: report.weatherCondition,
      summary: report.summary,
      supervisorRemarks: report.supervisorRemarks,
      additionalUpdates: report.additionalUpdates,
      status: 'finalized',
    );
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report marked as finalized.')));
  }

  Widget _section(BuildContext context, {required String title, required String subtitle, required Widget child}) {
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AppSectionHeader(title: title, subtitle: subtitle),
      const SizedBox(height: AppSpacing.md),
      child,
    ]));
  }

  Widget _row(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 160, child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
        Expanded(child: Text(value.trim().isEmpty ? '-' : value, style: theme.textTheme.bodyMedium)),
      ]),
    );
  }

  Widget _metric(BuildContext context, String label, String value, Color color) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: AppSpacing.borderRadiusMd, border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: theme.textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700)),
        Text(label, style: theme.textTheme.bodySmall),
      ]),
    );
  }

  static AppStatus _obsStatus(String status) => switch (status) {
        'resolved' => AppStatus.success('Resolved'),
        'in_progress' => AppStatus.info('In Progress'),
        _ => AppStatus.warning('Open'),
      };

  static String _fmtDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static String _fmtDateTime(DateTime d) => '${_fmtDate(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  static String _fmtQty(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}
