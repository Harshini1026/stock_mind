import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/app_display_formatters.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../domain/inventory/stock_movement_display_mapper.dart';
import '../../domain/services/metrics_service.dart';
import '../common/common.dart';
import 'widgets/add_edit_product_sheet.dart';
import 'widgets/stock_adjustment_dialog.dart';

/// Redesigned Product Detail Screen:
/// - Gradient hero header with large category icon badge, product name, status chip,
///   big stock number with unit, and safety stock progress bar
/// - Dark navy full-width pill button "Adjust stock" with an arrow circle on the right
/// - Details card using LabelValueRow (selling price, cost price, margin, delivery days, expiry)
/// - Stock movement history timeline list with icon badges and localized notes
class ProductDetailScreen extends ConsumerWidget {
  final int productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final allProductsAsync = ref.watch(allProductsStreamProvider);
    final movementsAsync = ref.watch(
      _productMovementsStreamProvider(productId),
    );

    return allProductsAsync.when(
      loading: () => Scaffold(
        body: Center(child: CircularProgressIndicator(color: colors.primary)),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Error: $err')),
      ),
      data: (products) {
        final product = products.cast<Product?>().firstWhere(
          (p) => p?.id == productId,
          orElse: () => null,
        );

        if (product == null) {
          return Scaffold(
            appBar: AppBar(title: Text(context.l10n.productName)),
            body: Center(child: Text(context.l10n.productNotFound)),
          );
        }

        final now = DateTime.now();
        final isLowStock = MetricsService.isLowStock(product);
        final isExpiring = MetricsService.isExpiringSoon(product, now);
        final isExpired = MetricsService.isExpired(product, now);
        final daysUntilExp = MetricsService.daysUntilExpiry(product, now);

        final categoryIcon = _getCategoryIcon(product.category);
        final categoryColor = _getCategoryColor(product.category, colors);

        // Progress bar for stock vs safetyStock
        final progress = product.safetyStock > 0
            ? (product.stock / (product.safetyStock * 1.5)).clamp(0.0, 1.0)
            : (product.stock > 0 ? 1.0 : 0.0);

        return Scaffold(
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. GRADIENT HERO HEADER
                _ProductDetailHeroHeader(
                  product: product,
                  categoryIcon: categoryIcon,
                  categoryColor: categoryColor,
                  progress: progress,
                  isLowStock: isLowStock,
                  isExpiring: isExpiring,
                  isExpired: isExpired,
                  daysUntilExp: daysUntilExp,
                  onEditPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) =>
                          AddEditProductSheet(productToEdit: product),
                    );
                  },
                ),

                const SizedBox(height: 16),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 2. DARK NAVY PILL BUTTON "ADJUST STOCK"
                      _AdjustStockButton(product: product),

                      const SizedBox(height: 20),

                      // 3. PRICING & SUPPLY CHAIN CARD
                      _PricingDetailsCard(product: product),

                      const SizedBox(height: 24),

                      // 4. STOCK MOVEMENT LEDGER TIMELINE
                      _StockMovementLedgerSection(
                        product: product,
                        movementsAsync: movementsAsync,
                      ),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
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
// 1. GRADIENT HERO HEADER
// =============================================================================
class _ProductDetailHeroHeader extends StatelessWidget {
  final Product product;
  final IconData categoryIcon;
  final Color categoryColor;
  final double progress;
  final bool isLowStock;
  final bool isExpiring;
  final bool isExpired;
  final int? daysUntilExp;
  final VoidCallback onEditPressed;

  const _ProductDetailHeroHeader({
    required this.product,
    required this.categoryIcon,
    required this.categoryColor,
    required this.progress,
    required this.isLowStock,
    required this.isExpiring,
    required this.isExpired,
    required this.daysUntilExp,
    required this.onEditPressed,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: Container(
          decoration: BoxDecoration(
            gradient: HeroGradient.of(context),
          ),
          padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top navigation row (Back + Edit)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    iconColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    size: 40,
                    iconSize: 20,
                    onTap: () => Navigator.pop(context),
                  ),
                  CircleIconButton(
                    icon: Icons.edit_rounded,
                    iconColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    size: 40,
                    iconSize: 20,
                    onTap: onEditPressed,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Large Category Icon Badge + Product Name
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBadge(
                    icon: categoryIcon,
                    color: categoryColor,
                    size: 54,
                    iconSize: 28,
                    radius: 16,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                context.formatCategory(product.category),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            _buildStatusBadge(context),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // Big Stock Number & Safety Stock Label
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.currentStock,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${product.stock.toStringAsFixed(product.stock == product.stock.roundToDouble() ? 0 : 1)} ${context.formatUnit(product.unit)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      '${l10n.safetyStock}: ${product.safetyStock.toStringAsFixed(product.safetyStock == product.safetyStock.roundToDouble() ? 0 : 1)} ${context.formatUnit(product.unit)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Safety Stock Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    product.stock <= product.safetyStock
                        ? semantics.error
                        : (product.stock <= product.safetyStock * 1.25
                            ? semantics.warning
                            : semantics.success),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context) {
    if (isExpired) {
      return StatusChip.expired();
    }
    if (isExpiring) {
      return StatusChip.expiring(
        label: context.l10n.statusExpiringInDays(daysUntilExp ?? 0),
      );
    }
    if (isLowStock) {
      return StatusChip.lowStock();
    }
    return StatusChip.ok(label: context.l10n.healthyStock);
  }
}

// =============================================================================
// 2. DARK NAVY PILL BUTTON "ADJUST STOCK"
// =============================================================================
class _AdjustStockButton extends StatelessWidget {
  final Product product;

  const _AdjustStockButton({required this.product});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return PressableScale(
      onTap: () {
        showDialog(
          context: context,
          builder: (_) => StockAdjustmentDialog(product: product),
        );
      },
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.tune_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Text(
                  l10n.adjustStock,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 3. PRICING & SUPPLY CHAIN CARD
// =============================================================================
class _PricingDetailsCard extends StatelessWidget {
  final Product product;

  const _PricingDetailsCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;

    final diff = product.sellingPrice - product.costPrice;
    final marginPct = product.sellingPrice > 0
        ? ((diff / product.sellingPrice) * 100).toStringAsFixed(1)
        : '0.0';

    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: Icons.payments_rounded,
                color: colors.primary,
                size: 28,
                iconSize: 16,
                radius: 8,
              ),
              const SizedBox(width: 8),
              Text(
                context.appLanguage == AppLanguage.tamil
                    ? 'விலை & சப்ளை விபரம்'
                    : 'Pricing & Supply Chain',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: colors.outline.withValues(alpha: 0.15)),
          const SizedBox(height: 8),
          LabelValueRow(
            label: l10n.sellingPrice,
            value: product.sellingPrice.toInr(),
          ),
          LabelValueRow(
            label: l10n.costPrice,
            value: product.costPrice.toInr(),
          ),
          LabelValueRow(
            label: l10n.grossMarginUnit,
            value: '${diff.toInr()} ($marginPct%)',
          ),
          LabelValueRow(
            label: l10n.deliveryDaysLabel,
            value: '${product.supplierDeliveryDays} ${l10n.daysSuffix}',
          ),
          LabelValueRow(
            label: l10n.expiryDate,
            value: product.expiryDate != null
                ? AppDateFormatter.formatDate(
                    product.expiryDate!,
                    language: context.appLanguage,
                  )
                : l10n.none,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. STOCK MOVEMENT LEDGER TIMELINE
// =============================================================================
class _StockMovementLedgerSection extends StatelessWidget {
  final Product product;
  final AsyncValue<List<StockMovement>> movementsAsync;

  const _StockMovementLedgerSection({
    required this.product,
    required this.movementsAsync,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;
    final isTamil = context.appLanguage == AppLanguage.tamil;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitleRow(
          title: isTamil ? 'ஸ்டாக் இயக்க வரலாறு' : 'Stock Movement History',
          trailing: movementsAsync.maybeWhen(
            data: (list) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                '${list.length} ${isTamil ? 'பதிவுகள்' : 'entries'}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
            orElse: () => null,
          ),
        ),
        const SizedBox(height: 10),
        movementsAsync.when(
          loading: () => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: CircularProgressIndicator(color: colors.primary),
            ),
          ),
          error: (err, _) => Center(
            child: Text('Error loading history: $err'),
          ),
          data: (movements) {
            if (movements.isEmpty) {
              return AppCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(24.0),
                child: Center(
                  child: Text(
                    l10n.noStockMovements,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ),
              );
            }

            return AppCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: movements.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  color: colors.outline.withValues(alpha: 0.12),
                ),
                itemBuilder: (context, index) {
                  final m = movements[index];
                  final isAddition = m.quantityChange > 0;
                  final isDeduction = m.quantityChange < 0;

                  IconData icon;
                  Color iconColor;

                  if (m.type == 'purchase') {
                    icon = Icons.add_shopping_cart_rounded;
                    iconColor = semantics.success;
                  } else if (m.type == 'sale') {
                    icon = Icons.point_of_sale_rounded;
                    iconColor = colors.primary;
                  } else {
                    icon = Icons.tune_rounded;
                    iconColor = semantics.warning;
                  }

                  final formattedChange =
                      '${isAddition ? '+' : ''}${m.quantityChange} ${context.formatUnit(product.unit)}';
                  final formattedTime = AppDateFormatter.formatDateTime(
                    m.createdAt,
                    language: context.appLanguage,
                  );
                  final localizedNote = StockMovementDisplayMapper.formatNote(
                    m.note,
                    context.appLanguage,
                  );
                  final localizedType =
                      StockMovementDisplayMapper.formatMovementType(
                        m.type,
                        context.appLanguage,
                      );

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: IconBadge(
                      icon: icon,
                      color: iconColor,
                      size: 40,
                      iconSize: 20,
                      radius: 12,
                    ),
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          formattedChange,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isAddition
                                ? semantics.success
                                : (isDeduction
                                    ? semantics.error
                                    : colors.onSurface),
                          ),
                        ),
                        Text(
                          '${isTamil ? 'மீதமுள்ள ஸ்டாக்' : 'Stock after'}: ${m.stockAfter}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            localizedNote,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: colors.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$formattedTime • ${isTamil ? 'வகை' : 'Type'}: $localizedType',
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

final _productMovementsStreamProvider =
    StreamProvider.family<List<StockMovement>, int>((ref, productId) {
      return ref
          .watch(stockMovementRepositoryProvider)
          .watchMovementsForProduct(productId);
    });
