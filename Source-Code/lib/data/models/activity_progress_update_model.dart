import '../../domain/entities/activity_progress_update.dart';

class ActivityProgressUpdateModel {
  const ActivityProgressUpdateModel({
    required this.id,
    required this.activityId,
    required this.projectId,
    required this.previousStatus,
    required this.newStatus,
    required this.previousPercent,
    required this.newPercent,
    required this.note,
    required this.changedAt,
  });

  final String id;
  final String activityId;
  final String projectId;
  final String previousStatus;
  final String newStatus;
  final int previousPercent;
  final int newPercent;
  final String note;
  final String changedAt;

  factory ActivityProgressUpdateModel.fromEntity(ActivityProgressUpdate entity) {
    return ActivityProgressUpdateModel(
      id: entity.id,
      activityId: entity.activityId,
      projectId: entity.projectId,
      previousStatus: entity.previousStatus,
      newStatus: entity.newStatus,
      previousPercent: entity.previousPercent,
      newPercent: entity.newPercent,
      note: entity.note,
      changedAt: entity.changedAt.toIso8601String(),
    );
  }

  factory ActivityProgressUpdateModel.fromMap(Map<String, Object?> map) {
    return ActivityProgressUpdateModel(
      id: map['id'] as String,
      activityId: map['activity_id'] as String,
      projectId: map['project_id'] as String,
      previousStatus: (map['previous_status'] as String?) ?? 'not_started',
      newStatus: (map['new_status'] as String?) ?? 'not_started',
      previousPercent: (map['previous_percent'] as num?)?.toInt() ?? 0,
      newPercent: (map['new_percent'] as num?)?.toInt() ?? 0,
      note: (map['note'] as String?) ?? '',
      changedAt: map['changed_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'activity_id': activityId,
      'project_id': projectId,
      'previous_status': previousStatus,
      'new_status': newStatus,
      'previous_percent': previousPercent,
      'new_percent': newPercent,
      'note': note,
      'changed_at': changedAt,
    };
  }

  ActivityProgressUpdate toEntity() => ActivityProgressUpdate(
        id: id,
        activityId: activityId,
        projectId: projectId,
        previousStatus: previousStatus,
        newStatus: newStatus,
        previousPercent: previousPercent,
        newPercent: newPercent,
        note: note,
        changedAt: DateTime.parse(changedAt),
      );
}