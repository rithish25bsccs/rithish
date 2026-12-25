class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.routeKind,
    this.projectId,
    this.activityId,
    this.workerId,
    this.materialId,
    this.reportProjectId,
    this.reportDate,
    this.isRead = false,
    this.severity = 'info',
    this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String message;
  final String routeKind; // project, activity, worker, material, report, attendance, materials
  final String? projectId;
  final String? activityId;
  final String? workerId;
  final String? materialId;
  final String? reportProjectId;
  final DateTime? reportDate;
  final bool isRead;
  final String severity; // info, warning, critical
  final DateTime? createdAt;

  AppNotificationItem copyWith({bool? isRead}) => AppNotificationItem(
        id: id,
        type: type,
        title: title,
        message: message,
        routeKind: routeKind,
        projectId: projectId,
        activityId: activityId,
        workerId: workerId,
        materialId: materialId,
        reportProjectId: reportProjectId,
        reportDate: reportDate,
        isRead: isRead ?? this.isRead,
        severity: severity,
        createdAt: createdAt,
      );
}