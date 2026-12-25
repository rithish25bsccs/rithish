class MaterialUsage {
  const MaterialUsage({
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
  final DateTime date;
  final String materialName;
  final double quantityUsed;
  final String unit;
  final String description;
  final DateTime? createdAt;
}