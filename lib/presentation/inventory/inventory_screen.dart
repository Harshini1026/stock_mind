import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_display_formatters.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/metrics_service.dart';
import '../common/common.dart';
import '../shell/app_shell.dart';
import 'product_detail_screen.dart';
import 'widgets/add_edit_product_sheet.dart';

/// State notifier for search query
class InventorySearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setSearch(String query) => state = query;
  void clear() => state = '';
}

final inventorySearchProvider =
    NotifierProvider<InventorySearchNotifier, String>(
      InventorySearchNotifier.new,
    );

/// State notifier for selected filter ('all', 'low_stock', 'expiring_soon', or category name)
class InventoryFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void setFilter(String filter) => state = filter;
}

final inventoryFilterProvider =
    NotifierProvider<InventoryFilterNotifier, String>(
      InventoryFilterNotifier.new,
    );

/// Main Inventory Screen
class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final allProductsAsync = ref.watch(allProductsStreamProvider);
    final searchQuery = ref.watch(inventorySearchProvider).trim().toLowerCase();
    final currentFilter = ref.watch(inventoryFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.inventoryTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, size: 28),
            tooltip: context.l10n.addProduct,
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
              onChanged: (val) =>
                  ref.read(inventorySearchProvider.notifier).setSearch(val),
              onClear: () => ref.read(inventorySearchProvider.notifier).clear(),
            ),
          ),

          // 2. Horizontal Filter Chips (All, Low Stock, Expiring Soon, Categories)
          _FilterChipsBar(
            selectedFilter: currentFilter,
            onSelectFilter: (filter) =>
                ref.read(inventoryFilterProvider.notifier).setFilter(filter),
          ),

          const SizedBox(height: 6),

          // 3. Product List
          Expanded(
            child: allProductsAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(color: colors.primary),
              ),
              error: (err, _) =>
                  Center(child: Text('Error loading inventory: $err')),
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
                      ref
                          .read(inventoryFilterProvider.notifier)
                          .setFilter('all');
                    },
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, kNavBarBottomPadding),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    return _ProductCard(
                      product: product,
                      searchQuery: searchQuery,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ProductDetailScreen(productId: product.id),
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
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          context.l10n.addProduct,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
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
    final colors = Theme.of(context).colorScheme;
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: context.l10n.searchProductHint,
        hintStyle: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
        prefixIcon: Icon(Icons.search_rounded, color: colors.primary),
        suffixIcon: _controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 20),
                onPressed: () {
                  _controller.clear();
                  widget.onClear();
                },
              )
            : null,
        filled: true,
        fillColor: colors.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.outline.withValues(alpha: 0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.outline.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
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
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final filterId = filter['id']!;
          String label = filter['label']!;
          if (filterId == 'all') {
            label = context.l10n.allFilter;
          } else if (filterId == 'low_stock') {
            label = '⚠️ ${context.l10n.lowStockFilter}';
          } else if (filterId == 'expiring_soon') {
            label = '⏰ ${context.l10n.expiringFilter}';
          }
          final isSelected =
              selectedFilter.toLowerCase() == filterId.toLowerCase();

          return FilterChip(
            label: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? colors.onPrimaryContainer
                    : colors.onSurface,
              ),
            ),
            selected: isSelected,
            selectedColor: colors.primaryContainer,
            backgroundColor: colors.surfaceContainer,
            checkmarkColor: colors.onPrimaryContainer,
            side: BorderSide(
              color: isSelected
                  ? colors.primary
                  : colors.outline.withValues(alpha: 0.3),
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
  final String searchQuery;
  final VoidCallback onTap;

  const _ProductCard({
    required this.product,
    this.searchQuery = '',
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final now = DateTime.now();
    final isLowStock = MetricsService.isLowStock(product);
    final isExpiring = MetricsService.isExpiringSoon(product, now);
    final isExpired = MetricsService.isExpired(product, now);
    final daysUntilExp = MetricsService.daysUntilExpiry(product, now);

    final isAliasMatch =
        searchQuery.trim().isNotEmpty &&
        product.aliases.toLowerCase().contains(
          searchQuery.trim().toLowerCase(),
        );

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
              // Line 1: product name (Expanded, maxLines 1, ellipsis) + selling price (bold, right-aligned)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    product.sellingPrice.toInr(),
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),

              if (isAliasMatch) ...[
                const SizedBox(height: 2),
                Text(
                  '🔍 ${product.aliases}',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              const SizedBox(height: 8),

              // Line 2: current stock with localized unit + StatusChip
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 15,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${product.stock.toStringAsFixed(product.stock == product.stock.roundToDouble() ? 0 : 1)} ${context.formatUnit(product.unit)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isLowStock
                              ? semantics.error
                              : colors.onSurface,
                        ),
                      ),
                    ],
                  ),

                  // Status Badge
                  _buildBadge(
                    context,
                    isLowStock,
                    isExpiring,
                    isExpired,
                    daysUntilExp,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(
    BuildContext context,
    bool isLowStock,
    bool isExpiring,
    bool isExpired,
    int? daysUntilExp,
  ) {
    if (isExpired) {
      return StatusChip.expired(isCompact: true);
    }
    if (isExpiring) {
      return StatusChip.expiring(
        label: context.l10n.statusExpiringInDays(daysUntilExp ?? 0),
        isCompact: true,
      );
    }
    if (isLowStock) {
      return StatusChip.lowStock(isCompact: true);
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
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 36,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              searchQuery.isNotEmpty
                  ? '${context.l10n.noProductsFound} ("$searchQuery")'
                  : context.l10n.noProductsFound,
              style: AppTextStyles.titleMedium.copyWith(
                color: colors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your search terms or reset filters.',
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onReset,
              child: Text(context.l10n.resetFilters),
            ),
          ],
        ),
      ),
    );
  }
}
