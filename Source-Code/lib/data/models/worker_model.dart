import '../../domain/entities/worker.dart';

class WorkerModel {
  const WorkerModel({
    required this.id,
    required this.workerId,
    required this.fullName,
    required this.jobRole,
    required this.contactNumber,
    required this.assignedProjectId,
    required this.employmentStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String workerId;
  final String fullName;
  final String jobRole;
  final String contactNumber;
  final String? assignedProjectId;
  final String employmentStatus;
  final String createdAt;
  final String updatedAt;

  factory WorkerModel.fromEntity(Worker entity) {
    return WorkerModel(
      id: entity.id,
      workerId: entity.workerId,
      fullName: entity.fullName,
      jobRole: entity.jobRole,
      contactNumber: entity.contactNumber,
      assignedProjectId: entity.assignedProjectId,
      employmentStatus: entity.employmentStatus,
      createdAt: entity.createdAt.toIso8601String(),
      updatedAt: entity.updatedAt.toIso8601String(),
    );
  }

  factory WorkerModel.fromMap(Map<String, Object?> map) {
    final now = DateTime.now().toIso8601String();
    return WorkerModel(
      id: map['id'] as String,
      workerId: (map['worker_code'] as String?) ?? '',
      fullName: (map['full_name'] as String?) ?? '',
      jobRole: (map['job_role'] as String?) ?? '',
      contactNumber: (map['contact_number'] as String?) ?? '',
      assignedProjectId: map['assigned_project_id'] as String?,
      employmentStatus: (map['employment_status'] as String?) ?? 'active',
      createdAt: (map['created_at'] as String?) ?? now,
      updatedAt: (map['updated_at'] as String?) ?? (map['created_at'] as String?) ?? now,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'worker_code': workerId,
      'full_name': fullName,
      'job_role': jobRole,
      'contact_number': contactNumber,
      'assigned_project_id': assignedProjectId,
      'employment_status': employmentStatus,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  Worker toEntity() => Worker(
        id: id,
        workerId: workerId,
        fullName: fullName,
        jobRole: jobRole,
        contactNumber: contactNumber,
        assignedProjectId: assignedProjectId,
        employmentStatus: employmentStatus,
        createdAt: DateTime.parse(createdAt),
        updatedAt: DateTime.parse(updatedAt),
      );
}