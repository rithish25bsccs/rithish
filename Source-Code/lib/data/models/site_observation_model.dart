import '../../domain/entities/site_observation.dart';

class SiteObservationModel {
  const SiteObservationModel({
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
  final String observedAt;
  final String category;
  final String title;
  final String description;
  final String priority;
  final String resolutionStatus;
  final String createdAt;
  final String updatedAt;

  factory SiteObservationModel.fromEntity(SiteObservation e) => SiteObservationModel(
        id: e.id,
        projectId: e.projectId,
        observedAt: e.observedAt.toIso8601String(),
        category: e.category,
        title: e.title,
        description: e.description,
        priority: e.priority,
        resolutionStatus: e.resolutionStatus,
        createdAt: e.createdAt.toIso8601String(),
        updatedAt: e.updatedAt.toIso8601String(),
      );

  factory SiteObservationModel.fromMap(Map<String, Object?> map) {
    final now = DateTime.now().toIso8601String();
    return SiteObservationModel(
      id: map['id'] as String,
      projectId: (map['project_id'] as String?) ?? '',
      observedAt: (map['observed_at'] as String?) ?? now,
      category: (map['category'] as String?) ?? 'General remark',
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      priority: (map['priority'] as String?) ?? 'medium',
      resolutionStatus: (map['resolution_status'] as String?) ?? 'open',
      createdAt: (map['created_at'] as String?) ?? now,
      updatedAt: (map['updated_at'] as String?) ?? now,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'project_id': projectId,
        'observed_at': observedAt,
        'category': category,
        'title': title,
        'description': description,
        'priority': priority,
        'resolution_status': resolutionStatus,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  SiteObservation toEntity() => SiteObservation(
        id: id,
        projectId: projectId,
        observedAt: DateTime.parse(observedAt),
        category: category,
        title: title,
        description: description,
        priority: priority,
        resolutionStatus: resolutionStatus,
        createdAt: DateTime.parse(createdAt),
        updatedAt: DateTime.parse(updatedAt),
      );
}