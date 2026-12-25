class WorkerAttendance {
  const WorkerAttendance({
    required this.id,
    required this.workerId,
    required this.projectId,
    required this.attendanceDate, // yyyy-mm-dd
    required this.status, // present, absent, half_day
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
  final DateTime createdAt;
  final DateTime updatedAt;

  WorkerAttendance copyWith({
    String? id,
    String? workerId,
    String? projectId,
    String? attendanceDate,
    String? status,
    String? remarks,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WorkerAttendance(
      id: id ?? this.id,
      workerId: workerId ?? this.workerId,
      projectId: projectId ?? this.projectId,
      attendanceDate: attendanceDate ?? this.attendanceDate,
      status: status ?? this.status,
      remarks: remarks ?? this.remarks,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

const List<String> kAttendanceStatuses = ['present', 'absent', 'half_day'];