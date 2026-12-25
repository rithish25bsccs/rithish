import '../../domain/entities/project.dart';
import '../../domain/enums/project_status.dart';

class ProjectModel {
  const ProjectModel({
    required this.id,
    required this.name,
    required this.location,
    required this.clientName,
    required this.siteSupervisor,
    required this.startDate,
    required this.expectedCompletionDate,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String location;
  final String clientName;
  final String siteSupervisor;
  final String startDate; // ISO yyyy-MM-dd
  final String expectedCompletionDate; // ISO yyyy-MM-dd
  final String description;
  final String status;
  final String createdAt;
  final String updatedAt;

  factory ProjectModel.fromEntity(Project entity) {
    return ProjectModel(
      id: entity.id,
      name: entity.name,
      location: entity.location,
      clientName: entity.clientName,
      siteSupervisor: entity.siteSupervisor,
      startDate: _dateOnly(entity.startDate),
      expectedCompletionDate: _dateOnly(entity.expectedCompletionDate),
      description: entity.description,
      status: entity.status.name,
      createdAt: entity.createdAt.toIso8601String(),
      updatedAt: entity.updatedAt.toIso8601String(),
    );
  }

  Project toEntity() {
    return Project(
      id: id,
      name: name,
      location: location,
      clientName: clientName,
      siteSupervisor: siteSupervisor,
      startDate: DateTime.parse(startDate),
      expectedCompletionDate: DateTime.parse(expectedCompletionDate),
      description: description,
      status: ProjectStatus.fromName(status),
      createdAt: DateTime.parse(createdAt),
      updatedAt: DateTime.parse(updatedAt),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'client_name': clientName,
      'site_supervisor': siteSupervisor,
      'start_date': startDate,
      'expected_completion_date': expectedCompletionDate,
      'description': description,
      'status': status,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory ProjectModel.fromMap(Map<String, Object?> map) {
    return ProjectModel(
      id: map['id'] as String,
      name: map['name'] as String,
      location: (map['location'] as String?) ?? '',
      clientName: (map['client_name'] as String?) ?? '',
      siteSupervisor: (map['site_supervisor'] as String?) ?? '',
      startDate: map['start_date'] as String,
      expectedCompletionDate: map['expected_completion_date'] as String,
      description: (map['description'] as String?) ?? '',
      status: (map['status'] as String?) ?? ProjectStatus.planned.name,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  static String _dateOnly(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.toIso8601String().split('T').first;
  }
}
