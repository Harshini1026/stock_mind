import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/metrics_service.dart';
import 'product_detail_screen.dart';
import 'widgets/add_edit_product_sheet.dart';

/// State notifier for search query
class InventorySearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setSearch(String query) => state = query;
  void clear() => state = '';
}

final inventorySearchProvider = NotifierProvider<InventorySearchNotifier, String>(
  InventorySearchNotifier.new,
);

/// State notifier for selected filter ('all', 'low_stock', 'expiring_soon', or category name)
class InventoryFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void setFilter(String filter) => state = filter;
}

final inventoryFilterProvider = NotifierProvider<InventoryFilterNotifier, String>(
  InventoryFilterNotifier.new,
);

/// Main Inventory Screen
class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allProductsAsync = ref.watch(allProductsStreamProvider);
    final searchQuery = ref.watch(inventorySearchProvider).trim().toLowerCase();
    final currentFilter = ref.watch(inventoryFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, size: 28),
            tooltip: 'Add Product',
            onPressed: () => _openAddProductSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Search Bar (matches name and aliases)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: _SearchBar(
              initialQuery: searchQuery,
              onChanged: (val) => ref.read(inventorySearchProvider.notifier).setSearch(val),
              onClear: () => ref.read(inventorySearchProvider.notifier).clear(),
            ),
          ),

          // 2. Horizontal Filter Chips (All, Low Stock, Expiring Soon, Categories)
          _FilterChipsBar(
            selectedFilter: currentFilter,
            onSelectFilter: (filter) => ref.read(inventoryFilterProvider.notifier).setFilter(filter),
          ),

          const SizedBox(height: 6),

          // 3. Product List
          Expanded(
            child: allProductsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primaryGreen),
              ),
              error: (err, _) => Center(
                child: Text('Error loading inventory: $err'),
              ),
              data: (products) {
                final filtered = _filterProducts(
                  products: products,
                  searchQuery: searchQuery,
                  filter: currentFilter,
                );

                if (filtered.isEmpty) {
                  return _EmptyInventoryView(
                    searchQuery: searchQuery,
                    filter: currentFilter,
                    onReset: () {
                      ref.read(inventorySearchProvider.notifier).clear();
                      ref.read(inventoryFilterProvider.notifier).setFilter('all');
                    },
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    return _ProductCard(
                      product: product,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProductDetailScreen(productId: product.id),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddProductSheet(context),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Product', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  void _openAddProductSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const AddEditProductSheet(),
    );
  }

  List<Product> _filterProducts({
    required List<Product> products,
    required String searchQuery,
    required String filter,
  }) {
    final now = DateTime.now();

    return products.where((product) {
      // 1. Text Search matching name OR aliases case-insensitively
      if (searchQuery.isNotEmpty) {
        final nameMatch = product.name.toLowerCase().contains(searchQuery);
        final aliasMatch = product.aliases.toLowerCase().contains(searchQuery);
        if (!nameMatch && !aliasMatch) return false;
      }

      // 2. Filter chips
      if (filter == 'all') {
        return true;
      } else if (filter == 'low_stock') {
        return MetricsService.isLowStock(product);
      } else if (filter == 'expiring_soon') {
        return MetricsService.isExpiringSoon(product, now);
      } else {
        return product.category.toLowerCase() == filter.toLowerCase();
      }
    }).toList();
  }
}

class _SearchBar extends StatefulWidget {
  final String initialQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchBar({
    required this.initialQuery,
    required this.onChanged,
    required this.onClear,
  });

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void didUpdateWidget(covariant _SearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != _controller.text) {
      _controller.text = widget.initialQuery;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: (val) {
        setState(() {});
        widget.onChanged(val);
      },
      decoration: InputDecoration(
        hintText: 'Search product or Tamil alias (e.g. sakkarai)...',
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primaryDark),
        suffixIcon: _controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 20),
                onPressed: () {
                  _controller.clear();
                  setState(() {});
                  widget.onClear();
                },
              )
            : null,
        filled: true,
        fillColor: AppColors.surfaceLightGreen,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
        ),
      ),
    );
  }
}

class _FilterChipsBar extends StatelessWidget {
  final String selectedFilter;
  final ValueChanged<String> onSelectFilter;

  const _FilterChipsBar({
    required this.selectedFilter,
    required this.onSelectFilter,
  });

  static const List<Map<String, String>> _filters = [
    {'id': 'all', 'label': 'All'},
    {'id': 'low_stock', 'label': '⚠️ Low stock'},
    {'id': 'expiring_soon', 'label': '⏰ Expiring soon'},
    {'id': 'Staples', 'label': 'Staples'},
    {'id': 'Oils', 'label': 'Oils'},
    {'id': 'Pulses', 'label': 'Pulses'},
    {'id': 'Beverages', 'label': 'Beverages'},
    {'id': 'Snacks', 'label': 'Snacks'},
    {'id': 'Dairy', 'label': 'Dairy'},
    {'id': 'Personal Care', 'label': 'Personal Care'},
    {'id': 'Household Care', 'label': 'Household Care'},
    {'id': 'Spices', 'label': 'Spices'},
    {'id': 'Instant Food', 'label': 'Instant Food'},
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final isSelected = selectedFilter.toLowerCase() == filter['id']!.toLowerCase();

          return FilterChip(
            label: Text(
              filter['label']!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            selected: isSelected,
            selectedColor: AppColors.primaryGreen,
            backgroundColor: AppColors.surfaceLightGreen,
            checkmarkColor: Colors.white,
            side: BorderSide(
              color: isSelected ? AppColors.primaryGreen : AppColors.border,
            ),
            onSelected: (_) => onSelectFilter(filter['id']!),
          );
        },
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const _ProductCard({
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isLowStock = MetricsService.isLowStock(product);
    final isExpiring = MetricsService.isExpiringSoon(product, now);
    final isExpired = MetricsService.isExpired(product, now);
    final daysUntilExp = MetricsService.daysUntilExpiry(product, now);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Name & Category
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: AppTextStyles.titleMedium.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${product.category} • ${product.aliases}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Selling Price
                  Text(
                    product.sellingPrice.toInr(),
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Stock Count and Badges Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Stock with unit
                  Row(
                    children: [
                      const Icon(Icons.inventory_2_outlined, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        'Stock: ',
                        style: AppTextStyles.bodySmall,
                      ),
                      Text(
                        '${product.stock} ${product.unit}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isLowStock ? AppColors.alertRed : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Cost: ${product.costPrice.toInr()}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),

                  // Status Badge
                  _buildBadge(isLowStock, isExpiring, isExpired, daysUntilExp),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(bool isLowStock, bool isExpiring, bool isExpired, int? daysUntilExp) {
    if (isExpired) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          'Expired',
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.black87),
        ),
      );
    }
    if (isExpiring) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.warningOrangeLight,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.warningOrange),
        ),
        child: Text(
          'Expiring in $daysUntilExp d',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.warningOrange),
        ),
      );
    }
    if (isLowStock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.alertRedLight,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.alertRed),
        ),
        child: const Text(
          'Low stock',
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.alertRed),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _EmptyInventoryView extends StatelessWidget {
  final String searchQuery;
  final String filter;
  final VoidCallback onReset;

  const _EmptyInventoryView({
    required this.searchQuery,
    required this.filter,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceGreenContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.search_off_rounded, size: 36, color: AppColors.primaryDark),
            ),
            const SizedBox(height: 16),
            Text(
              searchQuery.isNotEmpty
                  ? 'No products matching "$searchQuery"'
                  : 'No products in this category',
              style: AppTextStyles.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Try adjusting your search terms or reset filters.',
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onReset,
              child: const Text('Reset Search & Filters'),
            ),
          ],
        ),
      ),
    );
  }
}
