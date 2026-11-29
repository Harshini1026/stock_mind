import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/providers.dart';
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
            appBar: AppBar(title: const Text('Product')),
            body: const Center(child: Text('Product not found or deleted.')),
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
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                          _buildStatusBadge(isLowStock, isExpiring, isExpired, daysUntilExp),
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
                      const SizedBox(height: 6),
                      Text(
                        'Tamil/Voice Aliases: ${product.aliases}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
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
                                '${product.stock} ${product.unit}',
                                style: AppTextStyles.headlineMedium.copyWith(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: isLowStock ? semantics.error : colors.primary,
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
                                '${product.safetyStock} ${product.unit}',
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.tune_rounded),
                label: Text(
                  context.l10n.adjustStock,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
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
                        'Pricing & Supply Chain',
                        style: AppTextStyles.titleMedium.copyWith(color: colors.onSurface),
                      ),
                      const SizedBox(height: 12),
                      Divider(color: colors.outline.withValues(alpha: 0.2)),
                      const SizedBox(height: 8),
                      _detailRow(context.l10n.sellingPrice, product.sellingPrice.toInr()),
                      _detailRow(context.l10n.costPrice, product.costPrice.toInr()),
                      _detailRow(
                        'Gross Margin / Unit',
                        '${(product.sellingPrice - product.costPrice).toInr()} (${((product.sellingPrice - product.costPrice) / (product.sellingPrice > 0 ? product.sellingPrice : 1) * 100).toStringAsFixed(1)}%)',
                      ),
                      _detailRow(context.l10n.deliveryDaysLabel, '${product.supplierDeliveryDays} days'),
                      _detailRow(
                        'Expiry Date',
                        product.expiryDate != null
                            ? AppDateFormatter.formatDate(product.expiryDate!, language: context.l10n.language)
                            : context.l10n.noExpiryDate,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Stock Movement Ledger History Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Stock Movement Ledger',
                    style: AppTextStyles.titleMedium.copyWith(color: colors.onSurface),
                  ),
                  movementsAsync.when(
                    data: (list) => Text(
                      '${list.length} movements',
                      style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              movementsAsync.when(
                loading: () => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: CircularProgressIndicator(color: colors.primary),
                  ),
                ),
                error: (err, _) => Center(child: Text('Error loading history: $err')),
                data: (movements) {
                  if (movements.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Center(
                          child: Text(
                            'No stock movements recorded yet for this product.',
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

                        final formattedChange = '${isAddition ? '+' : ''}${m.quantityChange} ${product.unit}';
                        final formattedTime = DateFormat('d MMM yyyy, h:mm a').format(m.createdAt);

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                formattedChange,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isAddition
                                      ? semantics.success
                                      : (isDeduction ? semantics.error : colors.onSurface),
                                ),
                              ),
                              Text(
                                'Stock after: ${m.stockAfter}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text(
                                m.note ?? m.type.toUpperCase(),
                                style: AppTextStyles.bodySmall.copyWith(color: colors.onSurface),
                              ),
                              Text(
                                '$formattedTime • Type: ${m.type}',
                                style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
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

  Widget _buildStatusBadge(bool isLowStock, bool isExpiring, bool isExpired, int? daysUntilExp) {
    if (isExpired) {
      return StatusChip.expired();
    }
    if (isExpiring) {
      return StatusChip.expiring(
        label: 'Expiring in $daysUntilExp days',
      );
    }
    if (isLowStock) {
      return StatusChip.lowStock();
    }
    return StatusChip.ok(label: 'Healthy Stock');
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium),
          Text(value, style: AppTextStyles.titleMedium.copyWith(fontSize: 14)),
        ],
      ),
    );
  }
}

final _productMovementsStreamProvider = StreamProvider.family<List<StockMovement>, int>((ref, productId) {
  return ref.watch(stockMovementRepositoryProvider).watchMovementsForProduct(productId);
});
