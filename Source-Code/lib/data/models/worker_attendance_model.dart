import '../../domain/entities/worker_attendance.dart';

class WorkerAttendanceModel {
  const WorkerAttendanceModel({
    required this.id,
    required this.workerId,
    required this.projectId,
    required this.attendanceDate,
    required this.status,
    required this.remarks,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String workerId;
  final String projectId;
  final String attendanceDate;
  final String status;
  final String remarks;
  final String createdAt;
  final String updatedAt;

  factory WorkerAttendanceModel.fromEntity(WorkerAttendance entity) {
    return WorkerAttendanceModel(
      id: entity.id,
      workerId: entity.workerId,
      projectId: entity.projectId,
      attendanceDate: entity.attendanceDate,
      status: entity.status,
      remarks: entity.remarks,
      createdAt: entity.createdAt.toIso8601String(),
      updatedAt: entity.updatedAt.toIso8601String(),
    );
  }

  factory WorkerAttendanceModel.fromMap(Map<String, Object?> map) {
    final now = DateTime.now().toIso8601String();
    return WorkerAttendanceModel(
      id: map['id'] as String,
      workerId: (map['worker_id'] as String?) ?? '',
      projectId: (map['project_id'] as String?) ?? '',
      attendanceDate: (map['attendance_date'] as String?) ?? '',
      status: (map['status'] as String?) ?? 'present',
      remarks: (map['remarks'] as String?) ?? '',
      createdAt: (map['created_at'] as String?) ?? now,
      updatedAt: (map['updated_at'] as String?) ?? (map['created_at'] as String?) ?? now,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'worker_id': workerId,
        'project_id': projectId,
        'attendance_date': attendanceDate,
        'status': status,
        'remarks': remarks,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  WorkerAttendance toEntity() => WorkerAttendance(
        id: id,
        workerId: workerId,
        projectId: projectId,
        attendanceDate: attendanceDate,
        status: status,
        remarks: remarks,
        createdAt: DateTime.parse(createdAt),
        updatedAt: DateTime.parse(updatedAt),
      );
}