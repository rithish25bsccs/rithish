import '../../domain/entities/workforce_entry.dart';

class WorkforceEntryModel {
  const WorkforceEntryModel({
    required this.id,
    required this.projectId,
    required this.date,
    required this.role,
    required this.presentCount,
    required this.absentCount,
  });

  final String id;
  final String projectId;
  final String date;
  final String role;
  final int presentCount;
  final int absentCount;

  factory WorkforceEntryModel.fromMap(Map<String, Object?> map) {
    return WorkforceEntryModel(
      id: map['id'] as String,
      projectId: map['project_id'] as String,
      date: map['entry_date'] as String,
      role: (map['role'] as String?) ?? '',
      presentCount: (map['present_count'] as int?) ?? 0,
      absentCount: (map['absent_count'] as int?) ?? 0,
    );
  }

  WorkforceEntry toEntity() => WorkforceEntry(
        id: id,
        projectId: projectId,
        date: DateTime.parse(date),
        role: role,
        presentCount: presentCount,
        absentCount: absentCount,
      );
}
