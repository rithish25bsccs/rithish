class SiteObservation {
  const SiteObservation({
    required this.id,
    required this.projectId,
    required this.observedAt,
    required this.category,
    required this.title,
    required this.description,
    required this.priority,
    required this.resolutionStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final DateTime observedAt;
  final String category;
  final String title;
  final String description;
  final String priority; // low, medium, high, critical
  final String resolutionStatus; // open, in_progress, resolved
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isResolved => resolutionStatus == 'resolved';

  SiteObservation copyWith({
    String? id,
    String? projectId,
    DateTime? observedAt,
    String? category,
    String? title,
    String? description,
    String? priority,
    String? resolutionStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SiteObservation(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      observedAt: observedAt ?? this.observedAt,
      category: category ?? this.category,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      resolutionStatus: resolutionStatus ?? this.resolutionStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

const List<String> kObservationCategories = [
  'Site observation',
  'Work delay',
  'Weather condition',
  'Safety observation',
  'Quality issue',
  'Equipment update',
  'General remark',
];

const List<String> kObservationPriorities = ['low', 'medium', 'high', 'critical'];
const List<String> kObservationStatuses = ['open', 'in_progress', 'resolved'];