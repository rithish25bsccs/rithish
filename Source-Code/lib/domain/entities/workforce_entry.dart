class WorkforceEntry {
  const WorkforceEntry({
    required this.id,
    required this.projectId,
    required this.date,
    required this.role,
    required this.presentCount,
    required this.absentCount,
  });

  final String id;
  final String projectId;
  final DateTime date;
  final String role;
  final int presentCount;
  final int absentCount;
}
