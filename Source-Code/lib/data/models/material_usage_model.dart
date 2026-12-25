import '../../domain/entities/material_usage.dart';

class MaterialUsageModel {
  const MaterialUsageModel({
    required this.id,
    required this.projectId,
    required this.date,
    required this.materialName,
    required this.quantityUsed,
    required this.unit,
    this.materialId,
    this.description = '',
    this.createdAt,
  });

  final String id;
  final String projectId;
  final String? materialId;
  final String date;
  final String materialName;
  final double quantityUsed;
  final String unit;
  final String description;
  final String? createdAt;

  factory MaterialUsageModel.fromMap(Map<String, Object?> map) {
    return MaterialUsageModel(
      id: map['id'] as String,
      projectId: map['project_id'] as String,
      materialId: map['material_id'] as String?,
      date: map['usage_date'] as String,
      materialName: (map['material_name'] as String?) ?? '',
      quantityUsed: (map['quantity_used'] as num?)?.toDouble() ?? 0,
      unit: (map['unit'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      createdAt: map['created_at'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'project_id': projectId,
        'material_id': materialId,
        'usage_date': date,
        'material_name': materialName,
        'quantity_used': quantityUsed,
        'unit': unit,
        'description': description,
        'created_at': createdAt,
      };

  MaterialUsage toEntity() => MaterialUsage(
        id: id,
        projectId: projectId,
        materialId: materialId,
        date: DateTime.parse(date),
        materialName: materialName,
        quantityUsed: quantityUsed,
        unit: unit,
        description: description,
        createdAt: createdAt == null ? null : DateTime.tryParse(createdAt!),
      );
}