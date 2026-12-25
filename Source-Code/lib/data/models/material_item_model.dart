import '../../domain/entities/material_item.dart';

class MaterialItemModel {
  const MaterialItemModel({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.availableQuantity,
    required this.minimumStockLevel,
    required this.supplierName,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String category;
  final String unit;
  final double availableQuantity;
  final double minimumStockLevel;
  final String supplierName;
  final String notes;
  final String createdAt;
  final String updatedAt;

  factory MaterialItemModel.fromEntity(MaterialItem e) => MaterialItemModel(
        id: e.id,
        name: e.name,
        category: e.category,
        unit: e.unit,
        availableQuantity: e.availableQuantity,
        minimumStockLevel: e.minimumStockLevel,
        supplierName: e.supplierName,
        notes: e.notes,
        createdAt: e.createdAt.toIso8601String(),
        updatedAt: e.updatedAt.toIso8601String(),
      );

  factory MaterialItemModel.fromMap(Map<String, Object?> map) {
    final now = DateTime.now().toIso8601String();
    return MaterialItemModel(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'General',
      unit: (map['unit'] as String?) ?? '',
      availableQuantity: (map['available_quantity'] as num?)?.toDouble() ?? 0,
      minimumStockLevel: (map['minimum_stock_level'] as num?)?.toDouble() ?? 0,
      supplierName: (map['supplier_name'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      createdAt: (map['created_at'] as String?) ?? now,
      updatedAt: (map['updated_at'] as String?) ?? now,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'unit': unit,
        'available_quantity': availableQuantity,
        'minimum_stock_level': minimumStockLevel,
        'supplier_name': supplierName,
        'notes': notes,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  MaterialItem toEntity() => MaterialItem(
        id: id,
        name: name,
        category: category,
        unit: unit,
        availableQuantity: availableQuantity,
        minimumStockLevel: minimumStockLevel,
        supplierName: supplierName,
        notes: notes,
        createdAt: DateTime.parse(createdAt),
        updatedAt: DateTime.parse(updatedAt),
      );
}