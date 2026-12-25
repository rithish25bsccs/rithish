class MaterialItem {
  const MaterialItem({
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
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isLowStock => availableQuantity <= minimumStockLevel;

  MaterialItem copyWith({
    String? id,
    String? name,
    String? category,
    String? unit,
    double? availableQuantity,
    double? minimumStockLevel,
    String? supplierName,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MaterialItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      availableQuantity: availableQuantity ?? this.availableQuantity,
      minimumStockLevel: minimumStockLevel ?? this.minimumStockLevel,
      supplierName: supplierName ?? this.supplierName,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

const List<String> kMaterialCategories = [
  'Cement',
  'Aggregates',
  'Steel',
  'Bricks & Blocks',
  'Paint & Finishes',
  'Concrete',
  'Plumbing',
  'Electrical',
  'General',
];

const List<String> kMaterialUnits = [
  'bags',
  'kg',
  'tonnes',
  'cubic ft',
  'pieces',
  'liters',
  'm',
];