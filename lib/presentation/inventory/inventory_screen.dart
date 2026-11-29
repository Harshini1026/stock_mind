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

/// State notifier for selected filter ('all', 'low_stock', 'expiring_soon', 'healthy', or category name)
class InventoryFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void setFilter(String filter) => state = filter;
}

final inventoryFilterProvider =
    NotifierProvider<InventoryFilterNotifier, String>(
      InventoryFilterNotifier.new,
    );

/// Redesigned Inventory Screen:
/// - Gradient hero header with faint shelves image overlay, title, circular add button & integrated search
/// - 2x2 grid of summary filter tiles (All, Low Stock, Expiring, Healthy)
/// - Horizontally scrollable pill category chips
/// - Modern product cards with category icon badges, stock progress bars and price
class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final allProductsAsync = ref.watch(allProductsStreamProvider);
    final searchQuery = ref.watch(inventorySearchProvider).trim().toLowerCase();
    final currentFilter = ref.watch(inventoryFilterProvider);

    return Scaffold(
      body: SafeArea(
        top: false,
        bottom: false,
        child: allProductsAsync.when(
          loading: () => Center(
            child: CircularProgressIndicator(color: colors.primary),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'Error loading inventory: $err',
                style: TextStyle(color: colors.error),
              ),
            ),
          ),
          data: (products) {
            final now = DateTime.now();

            // Counts for 2x2 summary filter tiles
            final allCount = products.length;
            final lowStockCount =
                products.where((p) => MetricsService.isLowStock(p)).length;
            final expiringCount =
                products.where((p) => MetricsService.isExpiringSoon(p, now)).length;
            final healthyCount = products
                .where((p) =>
                    !MetricsService.isLowStock(p) &&
                    !MetricsService.isExpired(p, now))
                .length;

            final filtered = _filterProducts(
              products: products,
              searchQuery: searchQuery,
              filter: currentFilter,
              now: now,
            );

            // Extract unique categories for category pill chips
            final categories = [
              'Staples',
              'Oils',
              'Pulses',
              'Beverages',
              'Snacks',
              'Dairy',
              'Personal Care',
              'Household Care',
              'Spices',
              'Instant Food',
            ];

            return CustomScrollView(
              slivers: [
                // 1. HERO HEADER WITH INTEGRATED SEARCH
                SliverToBoxAdapter(
                  child: _InventoryHeroHeader(
                    searchQuery: searchQuery,
                    onSearchChanged: (val) => ref
                        .read(inventorySearchProvider.notifier)
                        .setSearch(val),
                    onClearSearch: () =>
                        ref.read(inventorySearchProvider.notifier).clear(),
                    onAddPressed: () => _openAddProductSheet(context),
                  ),
                ),

                // 2. 2x2 GRID OF TINTED SUMMARY FILTER TILES
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: _SummaryFilterGrid(
                      selectedFilter: currentFilter,
                      allCount: allCount,
                      lowStockCount: lowStockCount,
                      expiringCount: expiringCount,
                      healthyCount: healthyCount,
                      onFilterSelected: (filter) => ref
                          .read(inventoryFilterProvider.notifier)
                          .setFilter(filter),
                    ),
                  ),
                ),

                // 3. CATEGORY PILL CHIPS
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: _CategoryPillChips(
                      categories: categories,
                      selectedFilter: currentFilter,
                      onCategorySelected: (cat) => ref
                          .read(inventoryFilterProvider.notifier)
                          .setFilter(cat),
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 6)),

                // 4. PRODUCT LIST OR EMPTY STATE
                if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyInventoryView(
                      searchQuery: searchQuery,
                      filter: currentFilter,
                      onReset: () {
                        ref.read(inventorySearchProvider.notifier).clear();
                        ref
                            .read(inventoryFilterProvider.notifier)
                            .setFilter('all');
                      },
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      kNavBarBottomPadding,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final product = filtered[index];
                          return _ProductCard(
                            product: product,
                            searchQuery: searchQuery,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ProductDetailScreen(
                                    productId: product.id,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                        childCount: filtered.length,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _openAddProductSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddEditProductSheet(),
    );
  }

  List<Product> _filterProducts({
    required List<Product> products,
    required String searchQuery,
    required String filter,
    required DateTime now,
  }) {
    return products.where((product) {
      // 1. Text Search matching name OR aliases
      if (searchQuery.isNotEmpty) {
        final nameMatch = product.name.toLowerCase().contains(searchQuery);
        final aliasMatch = product.aliases.toLowerCase().contains(searchQuery);
        if (!nameMatch && !aliasMatch) return false;
      }

      // 2. Filter selection
      if (filter == 'all') {
        return true;
      } else if (filter == 'low_stock') {
        return MetricsService.isLowStock(product);
      } else if (filter == 'expiring_soon') {
        return MetricsService.isExpiringSoon(product, now);
      } else if (filter == 'healthy') {
        return !MetricsService.isLowStock(product) &&
            !MetricsService.isExpired(product, now);
      } else {
        return product.category.toLowerCase() == filter.toLowerCase();
      }
    }).toList();
  }
}

// =============================================================================
// 1. GRADIENT HERO HEADER WITH EMBEDDED SEARCH
// =============================================================================
class _InventoryHeroHeader extends StatelessWidget {
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onAddPressed;

  const _InventoryHeroHeader({
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final topPadding = MediaQuery.of(context).padding.top;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: Stack(
          children: [
            // Background gradient
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: HeroGradient.of(context),
                ),
              ),
            ),

            // Faint shop_shelves image overlay
            Positioned.fill(
              child: Opacity(
                opacity: 0.16,
                child: AppImage(
                  assetPath: AppAssets.shopShelves,
                  fallbackGradient: HeroGradient.of(context),
                  overlayGradient: LinearGradient(
                    colors: [
                      AppColors.navy.withValues(alpha: 0.8),
                      AppColors.navy.withValues(alpha: 0.95),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // Header Content
            Padding(
              padding: EdgeInsets.fromLTRB(16, topPadding + 12, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title row with Add button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.inventoryTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      CircleIconButton(
                        icon: Icons.add_rounded,
                        iconColor: AppColors.navy,
                        backgroundColor: Colors.white,
                        size: 42,
                        iconSize: 24,
                        onTap: onAddPressed,
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Integrated Search Field (White rounded container)
                  Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? colors.surfaceContainer
                          : AppColors.white,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TextField(
                      onChanged: onSearchChanged,
                      controller: TextEditingController(text: searchQuery)
                        ..selection = TextSelection.collapsed(
                          offset: searchQuery.length,
                        ),
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? colors.onSurface : AppColors.navy,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.searchProductHint,
                        hintStyle: TextStyle(
                          fontSize: 13.5,
                          color: isDark
                              ? colors.onSurfaceVariant
                              : AppColors.navy.withValues(alpha: 0.6),
                          fontWeight: FontWeight.normal,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.deepBlue,
                          size: 22,
                        ),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.clear_rounded,
                                  size: 18,
                                  color: AppColors.deepBlue,
                                ),
                                onPressed: onClearSearch,
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 2. 2x2 GRID OF TINTED SUMMARY FILTER TILES
// =============================================================================
class _SummaryFilterGrid extends StatelessWidget {
  final String selectedFilter;
  final int allCount;
  final int lowStockCount;
  final int expiringCount;
  final int healthyCount;
  final ValueChanged<String> onFilterSelected;

  const _SummaryFilterGrid({
    required this.selectedFilter,
    required this.allCount,
    required this.lowStockCount,
    required this.expiringCount,
    required this.healthyCount,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantics = context.semanticColors;
    final colors = Theme.of(context).colorScheme;

    final tiles = [
      (
        id: 'all',
        title: l10n.allFilter,
        count: allCount,
        icon: Icons.inventory_2_rounded,
        accentColor: colors.primary,
      ),
      (
        id: 'low_stock',
        title: l10n.lowStockFilter,
        count: lowStockCount,
        icon: Icons.warning_amber_rounded,
        accentColor: semantics.error,
      ),
      (
        id: 'expiring_soon',
        title: l10n.expiringFilter,
        count: expiringCount,
        icon: Icons.schedule_rounded,
        accentColor: semantics.warning,
      ),
      (
        id: 'healthy',
        title: l10n.healthyStock,
        count: healthyCount,
        icon: Icons.check_circle_outline_rounded,
        accentColor: semantics.success,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.3,
      ),
      itemBuilder: (ctx, i) {
        final item = tiles[i];
        final isSelected = selectedFilter.toLowerCase() == item.id.toLowerCase();

        return _SummaryFilterTile(
          title: item.title,
          count: item.count,
          icon: item.icon,
          accentColor: item.accentColor,
          isSelected: isSelected,
          onTap: () => onFilterSelected(item.id),
        );
      },
    );
  }
}

class _SummaryFilterTile extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _SummaryFilterTile({
    required this.title,
    required this.count,
    required this.icon,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isDark
              ? colors.surfaceContainer
              : (isSelected
                  ? accentColor.withValues(alpha: 0.12)
                  : AppColors.sky.withValues(alpha: 0.25)),
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(
            color: isSelected
                ? accentColor
                : colors.outline.withValues(alpha: 0.2),
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            IconBadge(
              icon: icon,
              color: accentColor,
              size: 34,
              iconSize: 18,
              radius: 10,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: isSelected ? accentColor : colors.onSurface,
                    ),
                  ),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: colors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 3. CATEGORY PILL CHIPS
// =============================================================================
class _CategoryPillChips extends StatelessWidget {
  final List<String> categories;
  final String selectedFilter;
  final ValueChanged<String> onCategorySelected;

  const _CategoryPillChips({
    required this.categories,
    required this.selectedFilter,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = selectedFilter.toLowerCase() == cat.toLowerCase();
          final localizedName = context.formatCategory(cat);

          return PressableScale(
            onTap: () => onCategorySelected(isSelected ? 'all' : cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.primary
                    : colors.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(
                  color: isSelected
                      ? colors.primary
                      : colors.outline.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                localizedName,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected ? colors.onPrimary : colors.onSurface,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// =============================================================================
// 4. PRODUCT CARD
// =============================================================================
class _ProductCard extends StatelessWidget {
  final Product product;
  final String searchQuery;
  final VoidCallback onTap;

  const _ProductCard({
    required this.product,
    required this.searchQuery,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final now = DateTime.now();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isLowStock = MetricsService.isLowStock(product);
    final isExpiring = MetricsService.isExpiringSoon(product, now);
    final isExpired = MetricsService.isExpired(product, now);
    final daysUntilExp = MetricsService.daysUntilExpiry(product, now);

    final isAliasMatch = searchQuery.trim().isNotEmpty &&
        product.aliases.toLowerCase().contains(searchQuery.trim().toLowerCase());

    // Category icon and color mapping
    final categoryIcon = _getCategoryIcon(product.category);
    final categoryColor = _getCategoryColor(product.category, colors);

    // Stock progress bar vs safetyStock
    final progress = product.safetyStock > 0
        ? (product.stock / (product.safetyStock * 1.5)).clamp(0.0, 1.0)
        : (product.stock > 0 ? 1.0 : 0.0);

    final progressColor = product.stock <= product.safetyStock
        ? semantics.error
        : (product.stock <= product.safetyStock * 1.25
            ? semantics.warning
            : semantics.success);

    return AppCard(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category Icon Badge
              IconBadge(
                icon: categoryIcon,
                color: categoryColor,
                size: 42,
                iconSize: 22,
                radius: 12,
              ),

              const SizedBox(width: 12),

              // Name & Category Chip
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: colors.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: categoryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        context.formatCategory(product.category),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: categoryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              // Price
              Text(
                product.sellingPrice.toInr(),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),

          // Search alias match subtitle
          if (isAliasMatch) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 54.0),
              child: Text(
                '🔍 ${product.aliases}',
                style: TextStyle(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: colors.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Stock Row with progress bar & status chip
          Row(
            children: [
              // Stock text + progress bar
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product.stock.toStringAsFixed(product.stock == product.stock.roundToDouble() ? 0 : 1)} ${context.formatUnit(product.unit)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: isLowStock ? semantics.error : colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: isDark
                            ? colors.surfaceContainerHighest
                            : colors.outline.withValues(alpha: 0.18),
                        valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              // Status Chip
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
    return StatusChip.ok(label: context.l10n.healthyStock, isCompact: true);
  }

  static IconData _getCategoryIcon(String category) {
    final cat = category.toLowerCase().trim();
    if (cat.contains('staple') ||
        cat.contains('grain') ||
        cat.contains('rice') ||
        cat.contains('flour') ||
        cat.contains('pulse') ||
        cat.contains('dal')) {
      return Icons.grain_rounded;
    } else if (cat.contains('oil')) {
      return Icons.water_drop_rounded;
    } else if (cat.contains('tea') ||
        cat.contains('coffee') ||
        cat.contains('beverage')) {
      return Icons.emoji_food_beverage_rounded;
    } else if (cat.contains('snack') ||
        cat.contains('biscuit') ||
        cat.contains('chip')) {
      return Icons.cookie_rounded;
    } else if (cat.contains('dairy') || cat.contains('milk')) {
      return Icons.local_drink_rounded;
    } else if (cat.contains('soap') ||
        cat.contains('personal') ||
        cat.contains('clean') ||
        cat.contains('detergent') ||
        cat.contains('household')) {
      return Icons.clean_hands_rounded;
    } else if (cat.contains('spice') || cat.contains('masala')) {
      return Icons.soup_kitchen_rounded;
    } else if (cat.contains('instant') || cat.contains('noodle')) {
      return Icons.ramen_dining_rounded;
    }
    return Icons.storefront_rounded;
  }

  static Color _getCategoryColor(String category, ColorScheme colors) {
    final cat = category.toLowerCase().trim();
    if (cat.contains('staple') ||
        cat.contains('grain') ||
        cat.contains('pulse')) {
      return const Color(0xFFE5A93C);
    } else if (cat.contains('oil')) {
      return const Color(0xFFE87A38);
    } else if (cat.contains('beverage') ||
        cat.contains('tea') ||
        cat.contains('coffee')) {
      return const Color(0xFF8D6E63);
    } else if (cat.contains('snack')) {
      return const Color(0xFFEC407A);
    } else if (cat.contains('dairy')) {
      return const Color(0xFF42A5F5);
    } else if (cat.contains('personal') ||
        cat.contains('soap') ||
        cat.contains('household')) {
      return const Color(0xFF26A69A);
    } else if (cat.contains('spice')) {
      return const Color(0xFFD32F2F);
    }
    return colors.primary;
  }
}

// =============================================================================
// EMPTY INVENTORY VIEW
// =============================================================================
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
    final l10n = context.l10n;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 40,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              searchQuery.isNotEmpty
                  ? '${l10n.noProductsFound} ("$searchQuery")'
                  : l10n.noProductsFound,
              style: AppTextStyles.titleMedium.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.bold,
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
            const SizedBox(height: 18),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              onPressed: onReset,
              child: Text(l10n.resetFilters),
            ),
          ],
        ),
      ),
    );
  }
}
