import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/core.dart';
import '../../../domain/entities/daily_report.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/site_photo.dart';
import '../../../services/daily_report_pdf_service.dart';
import '../../../state/app_store.dart';
import '../observations/observations_screen.dart';
import 'daily_progress_report_form_screen.dart';
import 'daily_progress_report_preview_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(
            title: 'Reports, Photos & Observations',
            subtitle: 'Manage site photographs, daily progress report history, and site observations/updates by project.',
            trailing: FilledButton.icon(
              onPressed: () async {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DailyProgressReportFormScreen()));
              },
              icon: const Icon(Icons.add_chart_outlined),
              label: const Text('Create report'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Material(
            color: Colors.transparent,
            child: TabBar(
              isScrollable: true,
              tabs: [Tab(text: 'Site Photos'), Tab(text: 'Observations'), Tab(text: 'Daily Reports')],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Expanded(
            child: TabBarView(
              children: [_SitePhotosTab(), ObservationsScreen(embed: true), _DailyReportsTab()],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyReportsTab extends StatefulWidget {
  const _DailyReportsTab();
  @override
  State<_DailyReportsTab> createState() => _DailyReportsTabState();
}

class _DailyReportsTabState extends State<_DailyReportsTab> {
  final _store = AppStore.instance;
  final _pdfService = const DailyReportPdfService();
  final _searchController = TextEditingController();

  String _projectFilter = 'all';
  String _statusFilter = 'all';
  DateTime? _dateFilter;
  bool _loading = false;
  String? _pdfLoadingId;
  List<DailyReport> _reports = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final projects = _store.projects;
    if (projects.isEmpty) {
      if (mounted) setState(() => _reports = const []);
      return;
    }
    setState(() => _loading = true);
    try {
      final List<DailyReport> items = [];
      final target = _projectFilter == 'all' ? projects.map((p) => p.id).toList() : <String>[_projectFilter];
      for (final pid in target) {
        final rows = await _store.getReportsForProject(pid);
        items.addAll(rows);
      }
      items.sort((a, b) {
        final d = b.reportDate.compareTo(a.reportDate);
        if (d != 0) return d;
        return b.createdAt.compareTo(a.createdAt);
      });
      if (!mounted) return;
      setState(() => _reports = items);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<DailyReport> get _filteredReports {
    final q = _searchController.text.trim().toLowerCase();
    return _reports.where((r) {
      if (_statusFilter != 'all' && _statusValue(r.status) != _statusFilter) return false;
      if (_dateFilter != null && !_sameDay(r.reportDate, _dateFilter!)) return false;
      if (q.isEmpty) return true;
      final project = (_store.projectNameById(r.projectId) ?? '').toLowerCase();
      final haystack = <String>[
        project,
        _fmtDate(r.reportDate),
        r.status,
        r.weatherCondition,
        r.summary,
        r.supervisorRemarks,
        r.additionalUpdates,
      ].join(' ').toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final projects = _store.projects;
        if (_projectFilter != 'all' && projects.every((p) => p.id != _projectFilter)) {
          _projectFilter = 'all';
        }
        final reports = _filteredReports;
        return ListView(
          children: [
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ResponsiveBuilder(
                  compact: (_) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Daily report history', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text('Previously created daily reports (stored locally) with project/date association.', style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.md),
                    _searchField(),
                    const SizedBox(height: AppSpacing.md),
                    _projectFilterField(projects),
                    const SizedBox(height: AppSpacing.md),
                    _dateFilterField(context),
                    const SizedBox(height: AppSpacing.md),
                    _statusFilterField(),
                    const SizedBox(height: AppSpacing.md),
                    Align(alignment: Alignment.centerLeft, child: _createBtn()),
                  ]),
                  medium: (_) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Daily report history', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text('Previously created daily reports (stored locally) with project/date association.', style: Theme.of(context).textTheme.bodySmall),
                      ])),
                      const SizedBox(width: AppSpacing.md),
                      _createBtn(),
                    ]),
                    const SizedBox(height: AppSpacing.md),
                    Row(children: [
                      Expanded(flex: 2, child: _searchField()),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: _projectFilterField(projects)),
                    ]),
                    const SizedBox(height: AppSpacing.md),
                    Row(children: [
                      Expanded(child: _dateFilterField(context)),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: _statusFilterField()),
                      const SizedBox(width: AppSpacing.md),
                      OutlinedButton.icon(onPressed: _clearFilters, icon: const Icon(Icons.filter_alt_off_outlined), label: const Text('Clear filters')),
                    ]),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_loading)
              const Padding(padding: EdgeInsets.all(AppSpacing.xl), child: Center(child: CircularProgressIndicator()))
            else if (_reports.isEmpty)
              AppCard(
                child: AppEmptyState(
                  icon: Icons.description_outlined,
                  title: 'No daily reports yet',
                  message: 'Create a daily progress report for a selected project and date. Reports are stored locally and remain associated with their original project and reporting date.',
                  actionLabel: 'Create report',
                  onAction: () => _openCreate(),
                ),
              )
            else if (reports.isEmpty)
              AppCard(
                child: AppEmptyState(
                  icon: Icons.search_off_outlined,
                  title: 'No matching reports',
                  message: 'Try a different search term or clear filters.',
                  actionLabel: 'Clear filters',
                  onAction: _clearFilters,
                ),
              )
            else
              ...reports.map((r) => Padding(padding: const EdgeInsets.only(bottom: AppSpacing.md), child: _reportCard(context, r))),
          ],
        );
      },
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        labelText: 'Search reports',
        hintText: 'Project, date, summary, weather, remarks...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchController.text.trim().isEmpty
            ? null
            : IconButton(onPressed: () { _searchController.clear(); setState(() {}); }, icon: const Icon(Icons.clear)),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _projectFilterField(List<Project> projects) {
    return DropdownButtonFormField<String>(
      value: _projectFilter,
      decoration: const InputDecoration(labelText: 'Project'),
      items: [
        const DropdownMenuItem(value: 'all', child: Text('All projects')),
        ...projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))),
      ],
      onChanged: (v) async {
        setState(() => _projectFilter = v ?? 'all');
        await _load();
      },
    );
  }

  Widget _dateFilterField(BuildContext context) {
    final label = _dateFilter == null ? 'All dates' : _fmtDate(_dateFilter!);
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _dateFilter ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );
        if (picked == null) return;
        setState(() => _dateFilter = DateTime(picked.year, picked.month, picked.day));
      },
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Date',
          prefixIcon: const Icon(Icons.calendar_today_outlined),
          suffixIcon: _dateFilter == null ? null : IconButton(onPressed: () => setState(() => _dateFilter = null), icon: const Icon(Icons.clear)),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _statusFilterField() {
    return DropdownButtonFormField<String>(
      value: _statusFilter,
      decoration: const InputDecoration(labelText: 'Status'),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('All statuses')),
        DropdownMenuItem(value: 'draft', child: Text('Draft')),
        DropdownMenuItem(value: 'finalized', child: Text('Finalized')),
      ],
      onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
    );
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _projectFilter = 'all';
      _statusFilter = 'all';
      _dateFilter = null;
    });
    _load();
  }

  Widget _createBtn() => FilledButton.icon(onPressed: () => _openCreate(), icon: const Icon(Icons.add), label: const Text('New report'));

  Future<void> _openCreate({DailyReport? report}) async {
    final result = await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DailyProgressReportFormScreen(initialProjectId: report?.projectId, initialDate: report?.reportDate),
    ));
    await _load();
    if (result is Map && result['projectId'] is String && result['reportDate'] is DateTime && mounted) {
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => DailyProgressReportPreviewScreen(projectId: result['projectId'] as String, reportDate: result['reportDate'] as DateTime),
      ));
      await _load();
    }
  }

  Future<void> _openPreview(DailyReport report) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DailyProgressReportPreviewScreen(projectId: report.projectId, reportDate: report.reportDate),
    ));
    await _load();
  }

  Future<void> _openPdf(DailyReport report) async {
    setState(() => _pdfLoadingId = report.id);
    try {
      final data = await _store.loadDailyProgressReportData(projectId: report.projectId, date: report.reportDate);
      final saved = await _store.getDailyReportForProjectDate(projectId: report.projectId, date: report.reportDate);
      await _pdfService.shareOrSave(data: data, report: saved ?? report);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not generate/open report PDF.')));
    } finally {
      if (mounted) setState(() => _pdfLoadingId = null);
    }
  }

  Widget _reportCard(BuildContext context, DailyReport report) {
    final theme = Theme.of(context);
    final projectName = _store.projectNameById(report.projectId) ?? 'Unknown project';
    final isFinal = _statusValue(report.status) == 'finalized';
    final status = isFinal ? AppStatus.success('Finalized') : AppStatus.warning('Draft');
    final date = _fmtDate(report.reportDate);
    final subtitle = <String>[
      if (report.weatherCondition.trim().isNotEmpty) 'Weather: ${report.weatherCondition.trim()}',
      if (report.summary.trim().isNotEmpty) report.summary.trim(),
    ].join('\n');
    final isPdfLoading = _pdfLoadingId == report.id;

    return AppCard(
      child: InkWell(
        onTap: () => _openPreview(report),
        borderRadius: AppSpacing.borderRadiusLg,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$projectName - $date', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text('Project/date: ${report.projectId.isEmpty ? "Unknown" : projectName} ? $date', style: theme.textTheme.bodySmall),
                ]),
              ),
              AppStatusBadge(status: status, compact: true),
            ]),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(subtitle, style: theme.textTheme.bodySmall, maxLines: 3, overflow: TextOverflow.ellipsis),
            ],
            if (report.supervisorRemarks.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text('Remarks: ${report.supervisorRemarks.trim()}', style: theme.textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
              TextButton.icon(onPressed: () => _openPreview(report), icon: const Icon(Icons.visibility_outlined), label: const Text('Open details')),
              if (!isFinal)
                TextButton.icon(onPressed: () => _openCreate(report: report), icon: const Icon(Icons.edit_outlined), label: const Text('Reopen draft')),
              TextButton.icon(
                onPressed: isPdfLoading ? null : () => _openPdf(report),
                icon: isPdfLoading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.picture_as_pdf_outlined),
                label: Text(isPdfLoading ? 'Generating...' : (isFinal ? 'Report PDF' : 'Generate PDF')),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  static String _statusValue(String status) {
    final s = status.trim().toLowerCase();
    return (s == 'final' || s == 'finalized') ? 'finalized' : 'draft';
  }

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
  static String _fmtDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

class _SitePhotosTab extends StatefulWidget {
  const _SitePhotosTab();
  @override
  State<_SitePhotosTab> createState() => _SitePhotosTabState();
}

class _SitePhotosTabState extends State<_SitePhotosTab> {
  final _store = AppStore.instance;
  final _picker = ImagePicker();
  final _captionController = TextEditingController();
  String _projectFilter = 'all';
  String? _selectedProjectId;
  DateTime _reportDate = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final projects = _store.projects;
        _selectedProjectId ??= projects.isNotEmpty ? projects.first.id : null;
        if (_selectedProjectId != null && projects.every((p) => p.id != _selectedProjectId)) {
          _selectedProjectId = projects.isNotEmpty ? projects.first.id : null;
        }
        final photos = _filteredPhotos();

        return ListView(
          children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const AppSectionHeader(title: 'Add site photograph', subtitle: 'Attach photos to a project and report date. Stored locally.'),
                const SizedBox(height: AppSpacing.md),
                ResponsiveBuilder(
                  compact: (_) => Column(children: [
                    _projectPicker(projects),
                    const SizedBox(height: AppSpacing.md),
                    _datePicker(context),
                  ]),
                  medium: (_) => Row(children: [Expanded(child: _projectPicker(projects)), const SizedBox(width: AppSpacing.md), Expanded(child: _datePicker(context))]),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _captionController,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Image description', hintText: 'e.g. Column formwork progress at Block A', alignLabelWithHint: true),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
                  FilledButton.icon(onPressed: (_saving || _selectedProjectId == null) ? null : () => _pickAndSave(ImageSource.camera), icon: const Icon(Icons.photo_camera_outlined), label: const Text('Capture photo')),
                  OutlinedButton.icon(onPressed: (_saving || _selectedProjectId == null) ? null : () => _pickAndSave(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: const Text('Choose from gallery')),
                  if (kIsWeb) const Padding(padding: EdgeInsets.only(top: 10), child: Text('Web fallback: camera capture depends on browser/device support; gallery selection works as fallback.')),
                ]),
                if (_saving) const Padding(padding: EdgeInsets.only(top: AppSpacing.md), child: LinearProgressIndicator()),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: ResponsiveBuilder(
                compact: (_) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Photo gallery', style: Theme.of(context).textTheme.titleMedium), const SizedBox(height: AppSpacing.sm), _filterProjectDropdown(projects)]),
                medium: (_) => Row(children: [Expanded(child: Text('Photo gallery', style: Theme.of(context).textTheme.titleMedium)), const SizedBox(width: AppSpacing.md), SizedBox(width: 280, child: _filterProjectDropdown(projects))]),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_store.photosLoading)
              const Padding(padding: EdgeInsets.all(AppSpacing.xl), child: Center(child: CircularProgressIndicator()))
            else if (_store.photosError != null)
              AppCard(child: AppEmptyState(icon: Icons.error_outline, title: 'Unable to load photos', message: _store.photosError!, actionLabel: 'Retry', onAction: _store.loadPhotos))
            else if (photos.isEmpty)
              const AppCard(child: AppEmptyState(icon: Icons.photo_library_outlined, title: 'No site photographs', message: 'Capture or select images to build a project photo record.'))
            else
              _gallery(context, photos),
          ],
        );
      },
    );
  }

  List<SitePhoto> _filteredPhotos() {
    final list = _projectFilter == 'all' ? _store.photos : _store.photosForProject(_projectFilter);
    return list;
  }

  Widget _projectPicker(List<Project> projects) {
    return DropdownButtonFormField<String>(
      value: _selectedProjectId,
      decoration: const InputDecoration(labelText: 'Project', prefixIcon: Icon(Icons.apartment_outlined)),
      items: projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _selectedProjectId = v),
    );
  }

  Widget _filterProjectDropdown(List<Project> projects) {
    final items = <DropdownMenuItem<String>>[
      const DropdownMenuItem(value: 'all', child: Text('All projects')),
      ...projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))),
    ];
    return DropdownButtonFormField<String>(
      value: items.any((i) => i.value == _projectFilter) ? _projectFilter : 'all',
      decoration: const InputDecoration(labelText: 'Filter by project'),
      items: items,
      onChanged: (v) => setState(() => _projectFilter = v ?? 'all'),
    );
  }

  Widget _datePicker(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: _reportDate, firstDate: DateTime(2020), lastDate: DateTime(2100));
        if (picked == null) return;
        setState(() => _reportDate = DateTime(picked.year, picked.month, picked.day));
      },
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InputDecorator(
        decoration: const InputDecoration(labelText: 'Report date', prefixIcon: Icon(Icons.calendar_today_outlined)),
        child: Text(_fmtDate(_reportDate)),
      ),
    );
  }

  Widget _gallery(BuildContext context, List<SitePhoto> photos) {
    return LayoutBuilder(builder: (context, constraints) {
      final cols = constraints.maxWidth >= 1000 ? 4 : constraints.maxWidth >= 700 ? 3 : 2;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: photos.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, crossAxisSpacing: AppSpacing.md, mainAxisSpacing: AppSpacing.md, childAspectRatio: 0.86),
        itemBuilder: (context, index) {
          final photo = photos[index];
          return InkWell(
            onTap: () => _preview(photo),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(AppSpacing.radiusMd), child: Container(width: double.infinity, color: Theme.of(context).colorScheme.surfaceContainerHigh, child: _image(photo, fit: BoxFit.cover)))),
                const SizedBox(height: AppSpacing.sm),
                Text(_store.projectNameById(photo.projectId) ?? 'Unknown project', style: Theme.of(context).textTheme.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(photo.caption.trim().isEmpty ? 'No description' : photo.caption.trim(), style: Theme.of(context).textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Row(children: [Expanded(child: Text(_fmtDate(photo.capturedAt), style: Theme.of(context).textTheme.labelSmall)), IconButton(onPressed: () => _confirmDelete(photo), icon: const Icon(Icons.delete_outline), tooltip: 'Delete photo', visualDensity: VisualDensity.compact)]),
              ]),
            ),
          );
        },
      );
    });
  }

  Future<void> _pickAndSave(ImageSource source) async {
    final projectId = _selectedProjectId;
    if (projectId == null) return;
    setState(() => _saving = true);
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 85, maxWidth: 1920);
      if (picked == null) return; // user cancelled / permission denied flow handled by picker
      final bytes = await picked.readAsBytes();
      final now = DateTime.now();
      // Store image bytes as base64 in local SQLite for cross-platform persistence (web + mobile).
      final photo = SitePhoto(
        id: 'photo_${now.microsecondsSinceEpoch}',
        projectId: projectId,
        filePath: picked.name, // reference name only; bytes stored in DB
        caption: _captionController.text.trim(),
        capturedAt: _reportDate,
        imageBase64: base64Encode(bytes),
        createdAt: now,
      );
      await _store.addSitePhoto(photo);
      if (!mounted) return;
      _captionController.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo saved locally.')));
    } catch (e) {
      if (!mounted) return;
      final msg = kIsWeb
          ? 'Could not access photo. Check browser permission/support and try gallery selection.'
          : 'Could not capture/select photo. Please check camera/gallery permission.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _preview(SitePhoto photo) async {
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(_store.projectNameById(photo.projectId) ?? 'Site photo', style: Theme.of(context).textTheme.titleMedium)),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ]),
            const SizedBox(height: AppSpacing.sm),
            Flexible(child: ClipRRect(borderRadius: BorderRadius.circular(AppSpacing.radiusMd), child: _image(photo, fit: BoxFit.contain))),
            const SizedBox(height: AppSpacing.sm),
            Text(photo.caption.trim().isEmpty ? 'No description' : photo.caption.trim()),
            const SizedBox(height: 4),
            Text('Report date: ${_fmtDate(photo.capturedAt)}', style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      ),
    );
  }

  Widget _image(SitePhoto photo, {required BoxFit fit}) {
    final b64 = photo.imageBase64;
    if (b64 != null && b64.isNotEmpty) {
      try {
        return Image.memory(base64Decode(b64), fit: fit);
      } catch (_) {}
    }
    // Legacy fallback (path-based records) - may not be available on web.
    final path = photo.filePath.trim();
    if (path.isNotEmpty && path.startsWith('http')) {
      return Image.network(path, fit: fit, errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image_outlined)));
    }
    return const Center(child: Icon(Icons.photo_outlined));
  }

  Future<void> _confirmDelete(SitePhoto photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete photo?'),
        content: const Text('This will remove the photo record from local storage.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    await _store.deleteSitePhoto(photo.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo deleted.')));
  }

  String _fmtDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
