import '../../domain/entities/daily_activity.dart';

class DailyActivityModel {
  const DailyActivityModel({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.assignedPerson,
    required this.date,
    required this.priority,
    required this.status,
    required this.completionPercent,
    required this.actualCompletionDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final String title;
  final String description;
  final String assignedPerson;
  final String date;
  final String priority;
  final String status;
  final int completionPercent;
  final String? actualCompletionDate;
  final String createdAt;
  final String updatedAt;

  factory DailyActivityModel.fromEntity(DailyActivity entity) {
    return DailyActivityModel(
      id: entity.id,
      projectId: entity.projectId,
      title: entity.title,
      description: entity.description,
      assignedPerson: entity.assignedPerson,
      date: _dateOnly(entity.date),
      priority: entity.priority,
      status: normalizeStatus(entity.status),
      completionPercent: entity.completionPercent.clamp(0, 100),
      actualCompletionDate: entity.actualCompletionDate == null ? null : _dateOnly(entity.actualCompletionDate!),
      createdAt: entity.createdAt.toIso8601String(),
      updatedAt: entity.updatedAt.toIso8601String(),
    );
  }

  factory DailyActivityModel.fromMap(Map<String, Object?> map) {
    final now = DateTime.now().toIso8601String();
    final rawStatus = (map['status'] as String?) ?? 'not_started';
    final status = normalizeStatus(rawStatus);
    final rawPercent = (map['completion_percent'] as num?)?.toInt();
    final percent = (rawPercent ?? (status == 'completed' ? 100 : 0)).clamp(0, 100);
    return DailyActivityModel(
      id: map['id'] as String,
      projectId: map['project_id'] as String,
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      assignedPerson: (map['assigned_person'] as String?) ?? '',
      date: map['activity_date'] as String,
      priority: (map['priority'] as String?) ?? 'medium',
      status: status,
      completionPercent: percent,
      actualCompletionDate: map['actual_completion_date'] as String?,
      createdAt: (map['created_at'] as String?) ?? now,
      updatedAt: (map['updated_at'] as String?) ?? (map['created_at'] as String?) ?? now,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'project_id': projectId,
      'title': title,
      'description': description,
      'assigned_person': assignedPerson,
      'activity_date': date,
      'priority': priority,
      'status': status,
      'completion_percent': completionPercent,
      'actual_completion_date': actualCompletionDate,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  DailyActivity toEntity() => DailyActivity(
        id: id,
        projectId: projectId,
        title: title,
        description: description,
        assignedPerson: assignedPerson,
        date: DateTime.parse(date),
        priority: priority,
        status: status,
        completionPercent: completionPercent,
        actualCompletionDate: actualCompletionDate == null ? null : DateTime.parse(actualCompletionDate!),
        createdAt: DateTime.parse(createdAt),
        updatedAt: DateTime.parse(updatedAt),
      );

  static String normalizeStatus(String value) {
    switch (value) {
      case 'planned':
        return 'not_started';
      case 'blocked':
        return 'delayed';
      case 'not_started':
      case 'in_progress':
      case 'completed':
      case 'delayed':
        return value;
      default:
        return 'not_started';
    }
  }

  static String _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day).toIso8601String().split('T').first;
}