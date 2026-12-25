import '../enums/project_status.dart';

class Project {
  const Project({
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
  final DateTime startDate;
  final DateTime expectedCompletionDate;
  final String description;
  final ProjectStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  Project copyWith({
    String? id,
    String? name,
    String? location,
    String? clientName,
    String? siteSupervisor,
    DateTime? startDate,
    DateTime? expectedCompletionDate,
    String? description,
    ProjectStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      clientName: clientName ?? this.clientName,
      siteSupervisor: siteSupervisor ?? this.siteSupervisor,
      startDate: startDate ?? this.startDate,
      expectedCompletionDate: expectedCompletionDate ?? this.expectedCompletionDate,
      description: description ?? this.description,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
