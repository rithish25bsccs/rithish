import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/material_item.dart';
import '../../../state/app_store.dart';

class MaterialFormScreen extends StatefulWidget {
  const MaterialFormScreen({super.key, this.material});

  final MaterialItem? material;
  bool get isEditing => material != null;

  @override
  State<MaterialFormScreen> createState() => _MaterialFormScreenState();
}

class _MaterialFormScreenState extends State<MaterialFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _store = AppStore.instance;
  late final TextEditingController _nameController;
  late final TextEditingController _categoryOtherController;
  late final TextEditingController _unitOtherController;
  late final TextEditingController _qtyController;
  late final TextEditingController _minStockController;
  late final TextEditingController _supplierController;
  late final TextEditingController _notesController;

  String? _category;
  String? _unit;
  bool _saving = false;

  static const _categoryOptions = [
    'Cement',
    'Sand',
    'Steel',
    'Bricks',
    'Gravel',
    'Paint',
    'Concrete',
    'Aggregates',
    'Plumbing',
    'Electrical',
    'General',
    'Other',
  ];

  static const _unitOptions = [
    'bags',
    'kg',
    'tonnes',
    'cubic ft',
    'pieces',
    'liters',
    'm',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final m = widget.material;
    _nameController = TextEditingController(text: m?.name ?? '');
    _qtyController = TextEditingController(text: m == null ? '' : _fmtNum(m.availableQuantity));
    _minStockController = TextEditingController(text: m == null ? '' : _fmtNum(m.minimumStockLevel));
    _supplierController = TextEditingController(text: m?.supplierName ?? '');
    _notesController = TextEditingController(text: m?.notes ?? '');

    final cat = m?.category ?? '';
    if (cat.isEmpty) {
      _category = null;
      _categoryOtherController = TextEditingController();
    } else if (_categoryOptions.contains(cat)) {
      _category = cat;
      _categoryOtherController = TextEditingController();
    } else {
      _category = 'Other';
      _categoryOtherController = TextEditingController(text: cat);
    }

    final unit = m?.unit ?? '';
    if (unit.isEmpty) {
      _unit = null;
      _unitOtherController = TextEditingController();
    } else if (_unitOptions.contains(unit)) {
      _unit = unit;
      _unitOtherController = TextEditingController();
    } else {
      _unit = 'Other';
      _unitOtherController = TextEditingController(text: unit);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryOtherController.dispose();
    _unitOtherController.dispose();
    _qtyController.dispose();
    _minStockController.dispose();
    _supplierController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit material' : 'Add material')),
      body: SingleChildScrollView(
        padding: ResponsiveLayout.pagePadding(context),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.isEditing
                        ? 'Update material details and inventory levels.'
                        : 'Add a construction material to local inventory records.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    child: Column(
                      children: [
                        _nameField(),
                        const SizedBox(height: AppSpacing.md),
                        ResponsiveBuilder(
                          compact: (_) => Column(children: [
                            _categoryField(),
                            const SizedBox(height: AppSpacing.md),
                            _unitField(),
                          ]),
                          medium: (_) => Row(children: [
                            Expanded(child: _categoryField()),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: _unitField()),
                          ]),
                        ),
                        if (_category == 'Other') ...[
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _categoryOtherController,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(labelText: 'Specify category', prefixIcon: Icon(Icons.category_outlined)),
                            validator: (v) => (_category == 'Other' && (v == null || v.trim().isEmpty)) ? 'Please specify the category.' : null,
                          ),
                        ],
                        if (_unit == 'Other') ...[
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _unitOtherController,
                            decoration: const InputDecoration(labelText: 'Specify unit', hintText: 'e.g. bags, kg, cubic ft', prefixIcon: Icon(Icons.straighten)),
                            validator: (v) => (_unit == 'Other' && (v == null || v.trim().isEmpty)) ? 'Please specify the unit.' : null,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        ResponsiveBuilder(
                          compact: (_) => Column(children: [
                            _qtyField(),
                            const SizedBox(height: AppSpacing.md),
                            _minStockField(),
                          ]),
                          medium: (_) => Row(children: [
                            Expanded(child: _qtyField()),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: _minStockField()),
                          ]),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _supplierController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'Supplier name', prefixIcon: Icon(Icons.store_outlined)),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _notesController,
                          minLines: 2,
                          maxLines: 4,
                          decoration: const InputDecoration(labelText: 'Notes', hintText: 'Storage, quality, delivery notes...', alignLabelWithHint: true),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(child: OutlinedButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel'))),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppButton(
                          label: widget.isEditing ? 'Save changes' : 'Add material',
                          icon: Icons.save_outlined,
                          isLoading: _saving,
                          onPressed: _saving ? null : _save,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _nameField() {
    return TextFormField(
      controller: _nameController,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(labelText: 'Material name', hintText: 'e.g. Cement, Sand, Steel', prefixIcon: Icon(Icons.inventory_2_outlined)),
      validator: (v) => (v == null || v.trim().length < 2) ? 'Enter a material name.' : null,
    );
  }

  Widget _categoryField() {
    return DropdownButtonFormField<String>(
      value: _category,
      decoration: const InputDecoration(labelText: 'Material category', prefixIcon: Icon(Icons.category_outlined)),
      items: _categoryOptions.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
      onChanged: (v) => setState(() => _category = v),
      validator: (v) => (v == null || v.isEmpty) ? 'Select a category.' : null,
    );
  }

  Widget _unitField() {
    return DropdownButtonFormField<String>(
      value: _unit,
      decoration: const InputDecoration(labelText: 'Unit of measurement', prefixIcon: Icon(Icons.straighten)),
      items: _unitOptions.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
      onChanged: (v) => setState(() => _unit = v),
      validator: (v) => (v == null || v.isEmpty) ? 'Select a unit.' : null,
    );
  }

  Widget _qtyField() {
    return TextFormField(
      controller: _qtyController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: const InputDecoration(labelText: 'Available quantity', hintText: '0', prefixIcon: Icon(Icons.inventory_outlined)),
      validator: (v) {
        final n = double.tryParse((v ?? '').trim());
        if (n == null) return 'Enter a valid quantity.';
        if (n < 0) return 'Quantity cannot be negative.';
        return null;
      },
    );
  }

  Widget _minStockField() {
    return TextFormField(
      controller: _minStockController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: const InputDecoration(labelText: 'Minimum stock level', hintText: '0', prefixIcon: Icon(Icons.warning_amber_outlined)),
      validator: (v) {
        final n = double.tryParse((v ?? '').trim());
        if (n == null) return 'Enter a valid minimum stock level.';
        if (n < 0) return 'Minimum stock cannot be negative.';
        return null;
      },
    );
  }

  String _fmtNum(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  Future<void> _save() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    final category = _category == 'Other' ? _categoryOtherController.text.trim() : (_category ?? '');
    final unit = _unit == 'Other' ? _unitOtherController.text.trim() : (_unit ?? '');
    final item = MaterialItem(
      id: widget.material?.id ?? 'mat_${now.microsecondsSinceEpoch}',
      name: _nameController.text.trim(),
      category: category,
      unit: unit,
      availableQuantity: double.parse(_qtyController.text.trim()),
      minimumStockLevel: double.parse(_minStockController.text.trim()),
      supplierName: _supplierController.text.trim(),
      notes: _notesController.text.trim(),
      createdAt: widget.material?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      if (widget.isEditing) {
        await _store.updateMaterial(item);
      } else {
        await _store.addMaterial(item);
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.isEditing ? 'Material updated.' : 'Material added.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save material. Please try again.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
