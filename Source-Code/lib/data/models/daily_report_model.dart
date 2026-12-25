import '../../domain/entities/daily_report.dart';

class DailyReportModel {
  const DailyReportModel({
    required this.id,
    required this.projectId,
    required this.reportDate,
    required this.weatherCondition,
    required this.summary,
    required this.supervisorRemarks,
    required this.additionalUpdates,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String projectId;
  final String reportDate; // yyyy-mm-dd
  final String weatherCondition;
  final String summary;
  final String supervisorRemarks;
  final String additionalUpdates;
  final String status;
  final String? createdAt;

  factory DailyReportModel.fromEntity(DailyReport e) {
    String key(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return DailyReportModel(
      id: e.id,
      projectId: e.projectId,
      reportDate: key(e.reportDate),
      weatherCondition: e.weatherCondition,
      summary: e.summary,
      supervisorRemarks: e.supervisorRemarks,
      additionalUpdates: e.additionalUpdates,
      status: e.status,
      createdAt: e.createdAt.toIso8601String(),
    );
  }

  factory DailyReportModel.fromMap(Map<String, Object?> map) {
    return DailyReportModel(
      id: map['id'] as String,
      projectId: map['project_id'] as String,
      reportDate: (map['report_date'] as String?) ?? '',
      weatherCondition: (map['weather_condition'] as String?) ?? '',
      summary: (map['summary'] as String?) ?? '',
      supervisorRemarks: (map['supervisor_remarks'] as String?) ?? '',
      additionalUpdates: (map['additional_updates'] as String?) ?? '',
      status: (map['status'] as String?) ?? 'draft',
      createdAt: map['created_at'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'project_id': projectId,
        'report_date': reportDate,
        'weather_condition': weatherCondition,
        'summary': summary,
        'supervisor_remarks': supervisorRemarks,
        'additional_updates': additionalUpdates,
        'status': status,
        'created_at': createdAt,
      };

  DailyReport toEntity() {
    final parsed = DateTime.tryParse(reportDate) ?? DateTime.now();
    final created = createdAt == null ? parsed : (DateTime.tryParse(createdAt!) ?? parsed);
    return DailyReport(
      id: id,
      projectId: projectId,
      reportDate: DateTime(parsed.year, parsed.month, parsed.day),
      weatherCondition: weatherCondition,
      summary: summary,
      supervisorRemarks: supervisorRemarks,
      additionalUpdates: additionalUpdates,
      status: status,
      createdAt: created,
      updatedAt: created,
    );
  }
}
