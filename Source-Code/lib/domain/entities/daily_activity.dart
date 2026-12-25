class DailyActivity {
  const DailyActivity({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.assignedPerson,
    required this.date,
    required this.priority,
    required this.status,
    required this.completionPercent,
    required this.actualCompletionDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final String title;
  final String description;
  final String assignedPerson;
  final DateTime date;
  final String priority; // low, medium, high
  final String status; // not_started, in_progress, completed, delayed
  final int completionPercent; // 0-100
  final DateTime? actualCompletionDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted => status == 'completed' || completionPercent >= 100;
  bool get isPending => !isCompleted;
  bool get isDelayed => status == 'delayed';

  DailyActivity copyWith({
    String? id,
    String? projectId,
    String? title,
    String? description,
    String? assignedPerson,
    DateTime? date,
    String? priority,
    String? status,
    int? completionPercent,
    DateTime? actualCompletionDate,
    bool clearActualCompletionDate = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyActivity(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      title: title ?? this.title,
      description: description ?? this.description,
      assignedPerson: assignedPerson ?? this.assignedPerson,
      date: date ?? this.date,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      completionPercent: completionPercent ?? this.completionPercent,
      actualCompletionDate: clearActualCompletionDate ? null : (actualCompletionDate ?? this.actualCompletionDate),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}