class Worker {
  const Worker({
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

  final String id; // internal DB id
  final String workerId; // human-readable worker ID
  final String fullName;
  final String jobRole;
  final String contactNumber;
  final String? assignedProjectId;
  final String employmentStatus; // active, inactive, on_leave
  final DateTime createdAt;
  final DateTime updatedAt;

  Worker copyWith({
    String? id,
    String? workerId,
    String? fullName,
    String? jobRole,
    String? contactNumber,
    String? assignedProjectId,
    bool clearAssignedProjectId = false,
    String? employmentStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Worker(
      id: id ?? this.id,
      workerId: workerId ?? this.workerId,
      fullName: fullName ?? this.fullName,
      jobRole: jobRole ?? this.jobRole,
      contactNumber: contactNumber ?? this.contactNumber,
      assignedProjectId: clearAssignedProjectId ? null : (assignedProjectId ?? this.assignedProjectId),
      employmentStatus: employmentStatus ?? this.employmentStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

const List<String> kConstructionRoles = [
  'Mason',
  'Electrician',
  'Carpenter',
  'Plumber',
  'Painter',
  'Engineer',
  'General Labourer',
];

const List<String> kEmploymentStatuses = [
  'active',
  'inactive',
  'on_leave',
];