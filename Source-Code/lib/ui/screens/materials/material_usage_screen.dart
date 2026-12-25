import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/material_item.dart';
import '../../../domain/entities/material_usage.dart';
import '../../../domain/entities/project.dart';
import '../../../state/app_store.dart';

class MaterialUsageScreen extends StatefulWidget {
  const MaterialUsageScreen({super.key});

  @override
  State<MaterialUsageScreen> createState() => _MaterialUsageScreenState();
}

class _MaterialUsageScreenState extends State<MaterialUsageScreen> {
  final _store = AppStore.instance;
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  final _descController = TextEditingController();
  DateTime _usageDate = DateTime.now();
  String? _projectId;
  String? _materialId;
  String _projectFilter = 'all';
  bool _saving = false;

  @override
  void dispose() {
    _qtyController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final projects = _store.projects;
        final materials = _store.materials;
        _projectId ??= projects.isNotEmpty ? projects.first.id : null;
        _materialId ??= materials.isNotEmpty ? materials.first.id : null;
        if (_projectId != null && projects.every((p) => p.id != _projectId)) _projectId = projects.isNotEmpty ? projects.first.id : null;
        if (_materialId != null && materials.every((m) => m.id != _materialId)) _materialId = materials.isNotEmpty ? materials.first.id : null;

        final selectedMaterial = materials.where((m) => m.id == _materialId).cast<MaterialItem?>().firstWhere((m) => m != null, orElse: () => null);
        final history = _filteredHistory();

        return ListView(
          children: [
            AppCard(
              child: Form(
                key: _formKey,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const AppSectionHeader(title: 'Record material usage', subtitle: 'Log daily consumption and automatically update available inventory.'),
                  const SizedBox(height: AppSpacing.md),
                  ResponsiveBuilder(
                    compact: (_) => Column(children: [
                      _projectField(projects),
                      const SizedBox(height: AppSpacing.md),
                      _materialField(materials),
                      const SizedBox(height: AppSpacing.md),
                      _dateField(context),
                      const SizedBox(height: AppSpacing.md),
                      _qtyField(selectedMaterial),
                    ]),
                    medium: (_) => Column(children: [
                      Row(children: [Expanded(child: _projectField(projects)), const SizedBox(width: AppSpacing.md), Expanded(child: _materialField(materials))]),
                      const SizedBox(height: AppSpacing.md),
                      Row(children: [Expanded(child: _dateField(context)), const SizedBox(width: AppSpacing.md), Expanded(child: _qtyField(selectedMaterial))]),
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _descController,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Usage description', hintText: 'e.g. Foundation pour for block A', alignLabelWithHint: true),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (selectedMaterial != null) _stockInfo(context, selectedMaterial),
                  const SizedBox(height: AppSpacing.md),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AppButton(
                      label: 'Record usage',
                      icon: Icons.save_outlined,
                      isLoading: _saving,
                      onPressed: (_saving || projects.isEmpty || materials.isEmpty) ? null : _save,
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _lowStockWarnings(materials),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: ResponsiveBuilder(
                compact: (_) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Material consumption history', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  _historyProjectFilter(projects),
                ]),
                medium: (_) => Row(children: [
                  Expanded(child: Text('Material consumption history', style: Theme.of(context).textTheme.titleMedium)),
                  const SizedBox(width: AppSpacing.md),
                  SizedBox(width: 280, child: _historyProjectFilter(projects)),
                ]),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_store.materialUsageLoading)
              const Padding(padding: EdgeInsets.all(AppSpacing.xl), child: Center(child: CircularProgressIndicator()))
            else if (_store.materialUsageError != null)
              AppCard(child: AppEmptyState(icon: Icons.error_outline, title: 'Unable to load usage history', message: _store.materialUsageError!, actionLabel: 'Retry', onAction: _store.loadMaterialUsage))
            else if (history.isEmpty)
              const AppCard(child: AppEmptyState(icon: Icons.history, title: 'No material usage records', message: 'Recorded consumption will appear here and in the selected project\'s daily records.'))
            else
              ...history.map((u) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: AppCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(u.materialName, style: Theme.of(context).textTheme.titleMedium)),
                          Text(_fmtDate(u.date), style: Theme.of(context).textTheme.bodySmall),
                        ]),
                        const SizedBox(height: 4),
                        Text(_store.projectNameById(u.projectId) ?? 'Unknown project', style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(spacing: AppSpacing.md, runSpacing: AppSpacing.xs, children: [
                          _Info(icon: Icons.remove_circle_outline, label: 'Used: ${_fmtNum(u.quantityUsed)} ${u.unit}'),
                          _Info(icon: Icons.inventory_2_outlined, label: 'Remaining: ${_remainingStockLabel(u.materialId, u.unit)}'),
                        ]),
                        if (u.description.trim().isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(u.description.trim(), style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ]),
                    ),
                  )),
          ],
        );
      },
    );
  }

  List<MaterialUsage> _filteredHistory() {
    final list = _projectFilter == 'all' ? _store.materialUsageRecords : _store.materialUsageForProject(_projectFilter);
    return list;
  }

  Widget _projectField(List<Project> projects) {
    return DropdownButtonFormField<String>(
      value: _projectId,
      decoration: const InputDecoration(labelText: 'Project', prefixIcon: Icon(Icons.apartment_outlined)),
      items: projects.map<DropdownMenuItem<String>>((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _projectId = v),
      validator: (v) => v == null || v.isEmpty ? 'Select a project.' : null,
    );
  }

  Widget _materialField(List<MaterialItem> materials) {
    return DropdownButtonFormField<String>(
      value: _materialId,
      decoration: const InputDecoration(labelText: 'Material', prefixIcon: Icon(Icons.inventory_2_outlined)),
      items: materials.map((m) => DropdownMenuItem(value: m.id, child: Text('${m.name} (${_fmtNum(m.availableQuantity)} ${m.unit})', overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) => setState(() => _materialId = v),
      validator: (v) => v == null || v.isEmpty ? 'Select a material.' : null,
    );
  }

  Widget _dateField(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: _usageDate, firstDate: DateTime(2020), lastDate: DateTime(2100));
        if (picked == null) return;
        setState(() => _usageDate = DateTime(picked.year, picked.month, picked.day));
      },
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InputDecorator(
        decoration: const InputDecoration(labelText: 'Usage date', prefixIcon: Icon(Icons.calendar_today_outlined)),
        child: Text(_fmtDate(_usageDate)),
      ),
    );
  }

  Widget _qtyField(MaterialItem? selectedMaterial) {
    return TextFormField(
      controller: _qtyController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: 'Consumed quantity', hintText: '0', suffixText: selectedMaterial?.unit, prefixIcon: const Icon(Icons.scale_outlined)),
      validator: (v) {
        final n = double.tryParse((v ?? '').trim());
        if (n == null) return 'Enter a valid quantity.';
        if (n <= 0) return 'Quantity must be greater than zero.';
        if (selectedMaterial != null && n > selectedMaterial.availableQuantity) {
          return 'Cannot exceed available stock (${_fmtNum(selectedMaterial.availableQuantity)} ${selectedMaterial.unit}).';
        }
        return null;
      },
    );
  }

  Widget _stockInfo(BuildContext context, MaterialItem m) {
    final low = m.isLowStock;
    final color = low ? AppColors.warning : AppColors.success;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(AppSpacing.radiusSm), border: Border.all(color: color.withOpacity(0.2))),
      child: Text(
        'Available: ${_fmtNum(m.availableQuantity)} ${m.unit} - Minimum: ${_fmtNum(m.minimumStockLevel)} ${m.unit}${low ? ' - Low stock warning' : ''}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _lowStockWarnings(List<MaterialItem> materials) {
    final low = materials.where((m) => m.isLowStock).toList();
    if (low.isEmpty) return const SizedBox.shrink();
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.warning_amber_rounded, color: AppColors.warning), const SizedBox(width: AppSpacing.sm), Text('Low stock warnings', style: Theme.of(context).textTheme.titleMedium)]),
        const SizedBox(height: AppSpacing.sm),
        ...low.take(5).map((m) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('- ${m.name}: ${_fmtNum(m.availableQuantity)} ${m.unit} (min ${_fmtNum(m.minimumStockLevel)} ${m.unit})', style: Theme.of(context).textTheme.bodySmall),
            )),
      ]),
    );
  }

  Widget _historyProjectFilter(List<Project> projects) {
    final items = <DropdownMenuItem<String>>[
      const DropdownMenuItem(value: 'all', child: Text('All projects')),
      ...projects.map<DropdownMenuItem<String>>((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))),
    ];
    return DropdownButtonFormField<String>(
      value: items.any((i) => i.value == _projectFilter) ? _projectFilter : 'all',
      decoration: const InputDecoration(labelText: 'Filter history by project'),
      items: items,
      onChanged: (v) => setState(() => _projectFilter = v ?? 'all'),
    );
  }

  String _remainingStockLabel(String? materialId, String fallbackUnit) {
    if (materialId == null) return 'N/A';
    final m = _store.getMaterialById(materialId);
    if (m == null) return 'N/A';
    return '${_fmtNum(m.availableQuantity)} ${m.unit.isEmpty ? fallbackUnit : m.unit}';
  }

  Future<void> _save() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;
    final projectId = _projectId;
    final materialId = _materialId;
    if (projectId == null || materialId == null) return;
    setState(() => _saving = true);
    try {
      final qty = double.parse(_qtyController.text.trim());
      await _store.recordMaterialUsage(projectId: projectId, materialId: materialId, quantityUsed: qty, date: _usageDate, description: _descController.text);
      if (!mounted) return;
      _qtyController.clear();
      _descController.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Material usage recorded and inventory updated.')));
    } catch (e) {
      if (!mounted) return;
      final msg = e is StateError || e is ArgumentError ? e.toString().replaceFirst('Bad state: ', '').replaceFirst('Invalid argument(s): ', '') : 'Could not record material usage.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _fmtDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  String _fmtNum(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant), const SizedBox(width: 4), Flexible(child: Text(label, style: theme.textTheme.bodySmall))]);
  }
}