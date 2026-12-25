class DailyReport {
  const DailyReport({
    required this.id,
    required this.projectId,
    required this.reportDate,
    required this.weatherCondition,
    required this.summary,
    required this.supervisorRemarks,
    required this.additionalUpdates,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final DateTime reportDate;
  final String weatherCondition;
  final String summary;
  final String supervisorRemarks;
  final String additionalUpdates;
  final String status; // draft, final
  final DateTime createdAt;
  final DateTime updatedAt;

  DailyReport copyWith({
    String? id,
    String? projectId,
    DateTime? reportDate,
    String? weatherCondition,
    String? summary,
    String? supervisorRemarks,
    String? additionalUpdates,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyReport(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      reportDate: reportDate ?? this.reportDate,
      weatherCondition: weatherCondition ?? this.weatherCondition,
      summary: summary ?? this.summary,
      supervisorRemarks: supervisorRemarks ?? this.supervisorRemarks,
      additionalUpdates: additionalUpdates ?? this.additionalUpdates,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
