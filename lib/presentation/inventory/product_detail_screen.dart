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

/// Product Detail Screen showing all properties, badges, stock adjustment,
/// and live stock movement ledger history (newest first).
class ProductDetailScreen extends ConsumerWidget {
  final int productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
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

        return Scaffold(
          appBar: AppBar(
            title: Text(product.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: context.l10n.editProduct,
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    builder: (_) => AddEditProductSheet(productToEdit: product),
                  );
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              // Product Hero & Stock Overview Card
              Card(
                color: isLowStock
                    ? semantics.errorContainer.withValues(alpha: 0.4)
                    : colors.surfaceContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              product.category,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          ),
                          _buildStatusBadge(
                            isLowStock,
                            isExpiring,
                            isExpired,
                            daysUntilExp,
                            context,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        product.name,
                        style: AppTextStyles.headlineLarge.copyWith(
                          fontSize: 24,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(color: colors.outline.withValues(alpha: 0.2)),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.currentStock,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${product.stock} ${context.formatUnit(product.unit)}',
                                style: AppTextStyles.headlineMedium.copyWith(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: isLowStock
                                      ? semantics.error
                                      : colors.primary,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                context.l10n.safetyStock,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${product.safetyStock} ${context.formatUnit(product.unit)}',
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: colors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Prominent Adjust Stock Button
              FilledButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => StockAdjustmentDialog(product: product),
                  );
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.tune_rounded),
                label: Text(
                  context.l10n.adjustStock,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Pricing & Supplier Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.appLanguage == AppLanguage.tamil
                            ? 'விலை & சப்ளை விபரம்'
                            : 'Pricing & Supply Chain',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Divider(color: colors.outline.withValues(alpha: 0.2)),
                      const SizedBox(height: 8),
                      LabelValueRow(
                        label: context.l10n.sellingPrice,
                        value: product.sellingPrice.toInr(),
                      ),
                      LabelValueRow(
                        label: context.l10n.costPrice,
                        value: product.costPrice.toInr(),
                      ),
                      LabelValueRow(
                        label: context.l10n.grossMarginUnit,
                        value:
                            '${(product.sellingPrice - product.costPrice).toInr()} (${((product.sellingPrice - product.costPrice) / (product.sellingPrice > 0 ? product.sellingPrice : 1) * 100).toStringAsFixed(1)}%)',
                      ),
                      LabelValueRow(
                        label: context.l10n.deliveryDaysLabel,
                        value:
                            '${product.supplierDeliveryDays} ${context.l10n.daysSuffix}',
                      ),
                      LabelValueRow(
                        label: context.l10n.expiryDate,
                        value: product.expiryDate != null
                            ? AppDateFormatter.formatDate(
                                product.expiryDate!,
                                language: context.appLanguage,
                              )
                            : context.l10n.none,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Stock Movement Ledger History Section
              SectionTitleRow(
                title: context.appLanguage == AppLanguage.tamil
                    ? 'ஸ்டாக் இயக்க வரலாறு'
                    : 'Stock Movement Ledger',
                trailing: movementsAsync.maybeWhen(
                  data: (list) => Text(
                    '${list.length} ${context.appLanguage == AppLanguage.tamil ? 'பதிவுகள்' : 'movements'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  orElse: () => null,
                ),
              ),
              const SizedBox(height: 8),

              movementsAsync.when(
                loading: () => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: CircularProgressIndicator(color: colors.primary),
                  ),
                ),
                error: (err, _) => Center(child: Text('Error: $err')),
                data: (movements) {
                  if (movements.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Center(
                          child: Text(
                            context.l10n.noStockMovements,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  return Card(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: movements.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: colors.outline.withValues(alpha: 0.2),
                      ),
                      itemBuilder: (context, index) {
                        final m = movements[index];
                        final isAddition = m.quantityChange > 0;
                        final isDeduction = m.quantityChange < 0;

                        IconData icon;
                        Color iconColor;
                        Color iconBg;

                        if (m.type == 'purchase') {
                          icon = Icons.add_circle_outline_rounded;
                          iconColor = semantics.success;
                          iconBg = semantics.successContainer;
                        } else if (m.type == 'sale') {
                          icon = Icons.shopping_cart_outlined;
                          iconColor = colors.primary;
                          iconBg = colors.primaryContainer;
                        } else {
                          // manual
                          icon = Icons.edit_note_rounded;
                          iconColor = semantics.warning;
                          iconBg = semantics.warningContainer;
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
                            vertical: 4,
                          ),
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: iconBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icon, color: iconColor, size: 22),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(
                                  formattedChange,
                                  style: AppTextStyles.titleMedium.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: isAddition
                                        ? semantics.success
                                        : (isDeduction
                                              ? semantics.error
                                              : colors.onSurface),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                flex: 2,
                                child: Text(
                                  '${context.appLanguage == AppLanguage.tamil ? 'மீதமுள்ள ஸ்டாக்' : 'Stock after'}: ${m.stockAfter}',
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: colors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text(
                                localizedNote,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '$formattedTime • ${context.appLanguage == AppLanguage.tamil ? 'வகை' : 'Type'}: $localizedType',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colors.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(
    bool isLowStock,
    bool isExpiring,
    bool isExpired,
    int? daysUntilExp,
    BuildContext context,
  ) {
    if (isExpired) {
      return StatusChip.expired();
    }
    if (isExpiring) {
      return StatusChip.expiring(
        label: context.l10n.expiringInDays(daysUntilExp ?? 0),
      );
    }
    if (isLowStock) {
      return StatusChip.lowStock();
    }
    return StatusChip.ok(label: context.l10n.healthyStock);
  }
}

final _productMovementsStreamProvider =
    StreamProvider.family<List<StockMovement>, int>((ref, productId) {
      return ref
          .watch(stockMovementRepositoryProvider)
          .watchMovementsForProduct(productId);
    });
