import 'package:flutter/material.dart';

import '../../../core/core.dart';
import '../../../domain/entities/material_item.dart';
import '../../../state/app_store.dart';
import 'material_form_screen.dart';
import 'material_usage_screen.dart';

class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key});

  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionHeader(
            title: 'Materials',
            subtitle: 'Manage inventory and record daily material consumption by project.',
          ),
          const SizedBox(height: AppSpacing.md),
          const Material(
            color: Colors.transparent,
            child: TabBar(
              isScrollable: true,
              tabs: [
                Tab(text: 'Inventory'),
                Tab(text: 'Usage / Consumption'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Expanded(
            child: TabBarView(children: [_InventoryTab(), MaterialUsageScreen()]),
          ),
        ],
      ),
    );
  }
}

class _InventoryTab extends StatefulWidget {
  const _InventoryTab();

  @override
  State<_InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<_InventoryTab> {
  final AppStore _store = AppStore.instance;
  final _searchController = TextEditingController();
  String _query = '';
  String _categoryFilter = 'all';
  bool _lowStockOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final items = _filtered(_store.materials);
        return ListView(
          children: [
            Row(children: [
              Expanded(child: Text('Material inventory', style: Theme.of(context).textTheme.titleMedium)),
              FilledButton.icon(onPressed: () => _openForm(context), icon: const Icon(Icons.add), label: const Text('Add material')),
            ]),
            const SizedBox(height: AppSpacing.md),
            _summaryCards(_store.materials),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(labelText: 'Search materials', hintText: 'Name, category, supplier, notes', prefixIcon: Icon(Icons.search)),
                    onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ResponsiveBuilder(
                    compact: (_) => Column(children: [_categoryDropdown(_store.materials), const SizedBox(height: AppSpacing.sm), _lowStockSwitch()]),
                    medium: (_) => Row(children: [Expanded(child: _categoryDropdown(_store.materials)), const SizedBox(width: AppSpacing.md), Expanded(child: _lowStockSwitch())]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_store.materialsLoading)
              const Padding(padding: EdgeInsets.all(AppSpacing.xl), child: Center(child: CircularProgressIndicator()))
            else if (_store.materialsError != null)
              AppCard(child: AppEmptyState(icon: Icons.error_outline, title: 'Unable to load materials', message: _store.materialsError!, actionLabel: 'Retry', onAction: _store.loadMaterials))
            else if (_store.materials.isEmpty)
              AppCard(child: AppEmptyState(icon: Icons.inventory_2_outlined, title: 'No material records', message: 'Add materials like cement, sand, steel, bricks and paint to track available inventory.', actionLabel: 'Add material', onAction: () => _openForm(context)))
            else if (items.isEmpty)
              const AppCard(child: AppEmptyState(icon: Icons.search_off, title: 'No matching materials', message: 'Try a different search or category filter.'))
            else
              ...items.map((m) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _MaterialCard(material: m, onEdit: () => _openForm(context, material: m), onDelete: () => _confirmDelete(context, m)),
                  )),
          ],
        );
      },
    );
  }

  List<MaterialItem> _filtered(List<MaterialItem> items) {
    return items.where((m) {
      final q = _query;
      final matchesQuery = q.isEmpty || m.name.toLowerCase().contains(q) || m.category.toLowerCase().contains(q) || m.supplierName.toLowerCase().contains(q) || m.notes.toLowerCase().contains(q);
      final matchesCategory = _categoryFilter == 'all' || m.category == _categoryFilter;
      final matchesLowStock = !_lowStockOnly || m.isLowStock;
      return matchesQuery && matchesCategory && matchesLowStock;
    }).toList();
  }

  Widget _summaryCards(List<MaterialItem> materials) {
    final lowStock = materials.where((m) => m.isLowStock).length;
    final categories = materials.map((m) => m.category).where((c) => c.trim().isNotEmpty).toSet().length;
    final cards = [
      _Metric('Total materials', '${materials.length}', Icons.inventory_2_outlined, AppColors.info),
      _Metric('Low stock', '$lowStock', Icons.warning_amber_rounded, AppColors.warning),
      _Metric('Categories', '$categories', Icons.category_outlined, AppColors.primary),
    ];
    return ResponsiveBuilder(
      compact: (_) => Column(children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: AppSpacing.md), child: c)).toList()),
      medium: (_) => Row(children: [for (var i = 0; i < cards.length; i++) ...[Expanded(child: cards[i]), if (i != cards.length - 1) const SizedBox(width: AppSpacing.md)]]),
    );
  }

  Widget _categoryDropdown(List<MaterialItem> materials) {
    final cats = {'all', ...materials.map((m) => m.category).where((c) => c.trim().isNotEmpty)}.toList()
      ..sort((a, b) => a == 'all' ? -1 : b == 'all' ? 1 : a.toLowerCase().compareTo(b.toLowerCase()));
    return DropdownButtonFormField<String>(
      value: cats.contains(_categoryFilter) ? _categoryFilter : 'all',
      decoration: const InputDecoration(labelText: 'Filter by category'),
      items: cats.map((c) => DropdownMenuItem(value: c, child: Text(c == 'all' ? 'All categories' : c))).toList(),
      onChanged: (v) => setState(() => _categoryFilter = v ?? 'all'),
    );
  }

  Widget _lowStockSwitch() {
    return SwitchListTile.adaptive(contentPadding: EdgeInsets.zero, title: const Text('Show low stock only'), subtitle: const Text('Available quantity at or below minimum level'), value: _lowStockOnly, onChanged: (v) => setState(() => _lowStockOnly = v));
  }

  Future<void> _openForm(BuildContext context, {MaterialItem? material}) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => MaterialFormScreen(material: material)));
  }

  Future<void> _confirmDelete(BuildContext context, MaterialItem material) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete material?'),
        content: Text('Delete "${material.name}" from local inventory records?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    await _store.deleteMaterial(material.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Material deleted.')));
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.title, this.value, this.icon, this.color);
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(AppSpacing.radiusSm)), child: Icon(icon, color: color)),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: theme.textTheme.bodySmall), const SizedBox(height: 4), Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))])),
      ]),
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({required this.material, required this.onEdit, required this.onDelete});
  final MaterialItem material;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final low = material.isLowStock;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(material.name, style: theme.textTheme.titleMedium), const SizedBox(height: 2), Text(material.category, style: theme.textTheme.bodySmall)])),
          AppStatusBadge.colored(label: low ? 'Low stock' : 'In stock', color: low ? AppColors.warning : AppColors.success, compact: true),
          PopupMenuButton<String>(onSelected: (v) { if (v == 'edit') onEdit(); if (v == 'delete') onDelete(); }, itemBuilder: (context) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))]),
        ]),
        const SizedBox(height: AppSpacing.md),
        Wrap(spacing: AppSpacing.md, runSpacing: AppSpacing.xs, children: [
          _Info(icon: Icons.inventory_outlined, label: 'Available: ${_fmt(material.availableQuantity)} ${material.unit}'),
          _Info(icon: Icons.warning_amber_outlined, label: 'Min: ${_fmt(material.minimumStockLevel)} ${material.unit}'),
          _Info(icon: Icons.store_outlined, label: material.supplierName.isEmpty ? 'No supplier' : material.supplierName),
        ]),
        if (material.notes.trim().isNotEmpty) ...[const SizedBox(height: AppSpacing.sm), Text(material.notes.trim(), style: theme.textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis)],
      ]),
    );
  }
  String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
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