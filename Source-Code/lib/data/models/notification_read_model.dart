class NotificationReadModel {
  const NotificationReadModel({required this.notificationId, required this.readAt});
  final String notificationId;
  final String readAt;

  Map<String, Object?> toMap() => {'notification_id': notificationId, 'read_at': readAt};
  factory NotificationReadModel.fromMap(Map<String, Object?> map) => NotificationReadModel(
        notificationId: map['notification_id'] as String,
        readAt: (map['read_at'] as String?) ?? DateTime.now().toIso8601String(),
      );
}