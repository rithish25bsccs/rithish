import 'dart:typed_data';
import 'dart:convert';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../domain/entities/daily_report.dart';
import '../domain/entities/site_photo.dart';
import '../state/app_store.dart';

class DailyReportPdfService {
  const DailyReportPdfService();

  Future<Uint8List> build({
    required DailyProgressReportData data,
    DailyReport? report,
  }) async {
    final doc = pw.Document(title: 'SiteSupervisor Daily Progress Report', author: 'SiteSupervisor');
    // Use built-in PDF fonts for offline/portable generation (no network dependency).
    final theme = pw.ThemeData.withFont(
      base: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
      italic: pw.Font.helveticaOblique(),
      boldItalic: pw.Font.helveticaBoldOblique(),
    );
    final generatedAt = DateTime.now();

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 36),
          theme: theme,
          buildBackground: (_) => pw.Container(color: PdfColors.white),
        ),
        header: (context) => _buildHeader(context, data, report),
        footer: (context) => _buildFooter(context, generatedAt),
        build: (context) => [
          _sectionTitle('Project Information'),
          _projectInfo(data),
          pw.SizedBox(height: 10),
          _sectionTitle('Daily Activities and Progress'),
          _activitiesSection(data),
          pw.SizedBox(height: 10),
          _sectionTitle('Workforce Attendance'),
          _attendanceSection(data),
          pw.SizedBox(height: 10),
          _sectionTitle('Material Consumption'),
          _materialsSection(data),
          pw.SizedBox(height: 10),
          _sectionTitle('Site Photographs'),
          _photosSection(data),
          pw.SizedBox(height: 10),
          _sectionTitle('Site Observations'),
          _observationsSection(data),
          pw.SizedBox(height: 10),
          _sectionTitle('Weather, Summary & Supervisor Remarks'),
          _remarksSection(data, report),
          pw.SizedBox(height: 14),
          _sectionTitle('Supervisor Sign-off'),
          _signOffSection(data, report),
        ],
      ),
    );

    return doc.save();
  }

  Future<void> shareOrSave({
    required DailyProgressReportData data,
    DailyReport? report,
  }) async {
    final bytes = await build(data: data, report: report);
    final filename = _filename(data);
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }

  pw.Widget _buildHeader(pw.Context context, DailyProgressReportData data, DailyReport? report) {
    final status = _statusLabel(report?.status);
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      margin: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 1)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 34,
            height: 34,
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#1F5C45'),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            alignment: pw.Alignment.center,
            child: pw.Text('SS', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 12)),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('SiteSupervisor', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1F5C45'))),
              pw.Text('Daily Construction Progress Report', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
              pw.SizedBox(height: 2),
              pw.Text('${data.project.name}  |  ${_fmtDate(data.reportDate)}', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800)),
            ]),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: pw.BoxDecoration(
              color: status == 'Finalized' ? PdfColor.fromHex('#E7F5EE') : PdfColor.fromHex('#FFF6DD'),
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: status == 'Finalized' ? PdfColor.fromHex('#1F5C45') : PdfColor.fromHex('#C88A00')),
            ),
            child: pw.Text(status, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: status == 'Finalized' ? PdfColor.fromHex('#1F5C45') : PdfColor.fromHex('#8A5A00'))),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context, DateTime generatedAt) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.8))),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('SiteSupervisor | Generated ${_fmtDateTime(generatedAt)}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
          pw.Text('Page ${context.pageNumber} of ${context.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
        ],
      ),
    );
  }

  pw.Widget _projectInfo(DailyProgressReportData data) {
    final p = data.project;
    return _card([
      _kv('Project name', p.name),
      _kv('Location', p.location),
      _kv('Client', p.clientName),
      _kv('Site supervisor', p.siteSupervisor),
      _kv('Project status', p.status.label),
      _kv('Report date', _fmtDate(data.reportDate)),
    ]);
  }

  pw.Widget _activitiesSection(DailyProgressReportData data) {
    final total = data.completedActivities.length + data.inProgressActivities.length + data.pendingOrDelayedActivities.length;
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      _card([
        _kv('Completed activities', '${data.completedActivities.length}'),
        _kv('In-progress activities', '${data.inProgressActivities.length}'),
        _kv('Pending / delayed tasks', '${data.pendingOrDelayedActivities.length}'),
        _kv('Total activities (for report date)', '$total'),
      ]),
      pw.SizedBox(height: 6),
      _activityGroup('Completed activities', data.completedActivities),
      _activityGroup('In-progress activities', data.inProgressActivities),
      _activityGroup('Pending or delayed tasks', data.pendingOrDelayedActivities),
      if (total == 0) _empty('No activities recorded for this date.'),
    ]);
  }

  pw.Widget _activityGroup(String title, List items) {
    if (items.isEmpty) return pw.SizedBox();
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(title, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 3),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          columnWidths: {0: const pw.FlexColumnWidth(3), 1: const pw.FlexColumnWidth(1), 2: const pw.FlexColumnWidth(1.2)},
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey100),
              children: [_th('Activity / Task'), _th('Progress'), _th('Status')],
            ),
            for (final a in items)
              pw.TableRow(children: [
                _td((a.title ?? '').toString()),
                _td('${a.completionPercent}%'),
                _td(_activityStatus(a.status?.toString() ?? '')),
              ]),
          ],
        ),
      ]),
    );
  }

  pw.Widget _attendanceSection(DailyProgressReportData data) {
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      _card([
        _kv('Present', '${data.presentCount}'),
        _kv('Absent', '${data.absentCount}'),
        _kv('Half-day', '${data.halfDayCount}'),
        _kv('Marked attendance records', '${data.attendanceRecords.length}'),
      ]),
      pw.SizedBox(height: 4),
      if (data.attendanceRecords.isEmpty)
        _empty('No workforce attendance records for this date.')
      else
        pw.Text('Attendance figures are based on stored attendance records for the selected project and date.', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
    ]);
  }

  pw.Widget _materialsSection(DailyProgressReportData data) {
    if (data.materialUsage.isEmpty) {
      return _card([_empty('No material consumption recorded for this date.')]);
    }
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {0: const pw.FlexColumnWidth(2.2), 1: const pw.FlexColumnWidth(1), 2: const pw.FlexColumnWidth(2.5)},
      children: [
        pw.TableRow(decoration: const pw.BoxDecoration(color: PdfColors.grey100), children: [_th('Material'), _th('Quantity used'), _th('Description')]),
        for (final m in data.materialUsage)
          pw.TableRow(children: [
            _td(m.materialName),
            _td('${_fmtQty(m.quantityUsed)} ${m.unit}'.trim()),
            _td(m.description.trim().isEmpty ? '-' : m.description.trim()),
          ]),
      ],
    );
  }

  pw.Widget _photosSection(DailyProgressReportData data) {
    final photos = data.photos;
    if (photos.isEmpty) return _card([_empty('No site photographs attached for this date.')]);

    final widgets = <pw.Widget>[];
    for (final photo in photos) {
      widgets.add(_photoCard(photo));
    }
    return pw.Wrap(spacing: 8, runSpacing: 8, children: widgets);
  }

  pw.Widget _photoCard(SitePhoto photo) {
    final bytes = _decodeImage(photo.imageBase64);
    return pw.Container(
      width: 160,
      padding: const pw.EdgeInsets.all(4),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300, width: 0.5), borderRadius: pw.BorderRadius.circular(4)),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        if (bytes != null)
          pw.Container(
            height: 100,
            width: double.infinity,
            child: pw.ClipRRect(
              horizontalRadius: 3,
              verticalRadius: 3,
              child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.cover),
            ),
          )
        else
          pw.Container(height: 100, width: double.infinity, color: PdfColors.grey200, alignment: pw.Alignment.center, child: pw.Text('Photo unavailable', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600))),
        pw.SizedBox(height: 4),
        pw.Text(photo.caption.trim().isEmpty ? 'No description' : photo.caption.trim(), style: const pw.TextStyle(fontSize: 8)),
        pw.Text(_fmtDate(photo.capturedAt), style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
      ]),
    );
  }

  pw.Widget _observationsSection(DailyProgressReportData data) {
    if (data.observations.isEmpty) return _card([_empty('No site observations recorded for this date.')]);
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {0: const pw.FlexColumnWidth(1.2), 1: const pw.FlexColumnWidth(1.8), 2: const pw.FlexColumnWidth(2.6), 3: const pw.FlexColumnWidth(0.9)},
      children: [
        pw.TableRow(decoration: const pw.BoxDecoration(color: PdfColors.grey100), children: [_th('Category'), _th('Title'), _th('Details'), _th('Status')]),
        for (final o in data.observations)
          pw.TableRow(children: [
            _td(o.category),
            _td(o.title),
            _td([
              if (o.description.trim().isNotEmpty) o.description.trim(),
              'Priority: ${o.priority}',
              'Time: ${_fmtDateTime(o.observedAt)}',
            ].join('\n')),
            _td(_observationStatus(o.resolutionStatus)),
          ]),
      ],
    );
  }

  pw.Widget _remarksSection(DailyProgressReportData data, DailyReport? report) {
    final weather = report?.weatherCondition.trim().isNotEmpty == true
        ? report!.weatherCondition.trim()
        : (data.weatherObservations.isEmpty ? 'Not recorded.' : data.weatherObservations.map((o) => o.title).join('; '));
    final summary = report?.summary.trim().isNotEmpty == true ? report!.summary.trim() : 'Not saved.';
    final remarks = report?.supervisorRemarks.trim().isNotEmpty == true ? report!.supervisorRemarks.trim() : 'Not saved.';
    final additional = report?.additionalUpdates.trim().isNotEmpty == true ? report!.additionalUpdates.trim() : 'None.';
    return _card([
      _kv('Weather conditions', weather),
      _kv('Daily summary', summary),
      _kv('Supervisor remarks', remarks),
      _kv('Additional updates', additional),
    ]);
  }

  pw.Widget _signOffSection(DailyProgressReportData data, DailyReport? report) {
    final supervisor = data.project.siteSupervisor.trim().isEmpty ? '________________________' : data.project.siteSupervisor.trim();
    final status = _statusLabel(report?.status);
    return _card([
      _kv('Prepared by (Supervisor)', supervisor),
      _kv('Report status', status),
      pw.SizedBox(height: 10),
      pw.Row(children: [
        pw.Expanded(child: _signatureLine('Supervisor signature')),
        pw.SizedBox(width: 20),
        pw.Expanded(child: _signatureLine('Date')),
      ]),
      pw.SizedBox(height: 6),
      pw.Text('This report is generated from stored SiteSupervisor project records for the selected project and date.', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
    ]);
  }

  pw.Widget _signatureLine(String label) {
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Container(height: 22, decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey700, width: 0.8)))),
      pw.SizedBox(height: 3),
      pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
    ]);
  }

  pw.Widget _sectionTitle(String title) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 6),
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F2F7F5'), borderRadius: pw.BorderRadius.circular(3), border: pw.Border.all(color: PdfColor.fromHex('#D7E7E0'), width: 0.5)),
      child: pw.Text(title, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1F5C45'))),
    );
  }

  pw.Widget _card(List<pw.Widget> children) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300, width: 0.5), borderRadius: pw.BorderRadius.circular(4)),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: children),
    );
  }

  pw.Widget _kv(String key, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.SizedBox(width: 150, child: pw.Text(key, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
        pw.Expanded(child: pw.Text(value.trim().isEmpty ? '-' : value, style: const pw.TextStyle(fontSize: 9))),
      ]),
    );
  }

  pw.Widget _th(String text) => pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(text, style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)));
  pw.Widget _td(String text) => pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(text, style: const pw.TextStyle(fontSize: 8.5)));

  pw.Widget _empty(String message) => pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 2), child: pw.Text(message, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)));

  static Uint8List? _decodeImage(String? base64Data) {
    if (base64Data == null || base64Data.trim().isEmpty) return null;
    try {
      return base64Decode(base64Data);
    } catch (_) {
      return null;
    }
  }

  static String _statusLabel(String? status) {
    final s = (status ?? 'draft').toLowerCase().trim();
    if (s == 'final' || s == 'finalized') return 'Finalized';
    return 'Draft';
  }

  static String _activityStatus(String status) => switch (status) {
        'completed' => 'Completed',
        'in_progress' => 'In progress',
        'delayed' => 'Delayed',
        'not_started' => 'Not started',
        _ => status.isEmpty ? '-' : status,
      };

  static String _observationStatus(String status) => switch (status) {
        'resolved' => 'Resolved',
        'in_progress' => 'In progress',
        'open' => 'Open',
        _ => status.isEmpty ? '-' : status,
      };

  static String _fmtDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static String _fmtDateTime(DateTime d) {
    final date = _fmtDate(d);
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '$date $hh:$mm';
  }

  static String _fmtQty(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  static String _filename(DailyProgressReportData data) {
    final project = data.project.name.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
    final date = _fmtDate(data.reportDate);
    final safeProject = project.isEmpty ? 'project' : project;
    return 'sitesupervisor-daily-report-$safeProject-$date.pdf';
  }
}
