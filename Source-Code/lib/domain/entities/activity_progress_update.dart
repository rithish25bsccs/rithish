class ActivityProgressUpdate {
  const ActivityProgressUpdate({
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
  final DateTime changedAt;
}