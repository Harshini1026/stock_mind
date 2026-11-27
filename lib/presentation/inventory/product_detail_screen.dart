import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../domain/services/metrics_service.dart';
import 'widgets/add_edit_product_sheet.dart';
import 'widgets/stock_adjustment_dialog.dart';

/// Product Detail Screen showing all properties, badges, stock adjustment,
/// and live stock movement ledger history (newest first).
class ProductDetailScreen extends ConsumerWidget {
  final int productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allProductsAsync = ref.watch(allProductsStreamProvider);
    final movementsAsync = ref.watch(
      _productMovementsStreamProvider(productId),
    );

    return allProductsAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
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
                tooltip: 'Edit Product',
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
                color: isLowStock ? AppColors.alertRedLight : AppColors.surfaceLightGreen,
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
                              color: AppColors.surfaceGreenContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              product.category,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                          _buildStatusBadge(isLowStock, isExpiring, isExpired, daysUntilExp),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        product.name,
                        style: AppTextStyles.headlineLarge.copyWith(fontSize: 24),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tamil/Voice Aliases: ${product.aliases}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Current Stock', style: AppTextStyles.bodySmall),
                              const SizedBox(height: 2),
                              Text(
                                '${product.stock} ${product.unit}',
                                style: AppTextStyles.headlineMedium.copyWith(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: isLowStock ? AppColors.alertRed : AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Safety Stock Threshold', style: AppTextStyles.bodySmall),
                              const SizedBox(height: 2),
                              Text(
                                '${product.safetyStock} ${product.unit}',
                                style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w700),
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
                  backgroundColor: AppColors.primaryGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.tune_rounded),
                label: const Text(
                  'Adjust Stock (Add / Remove / Set Count)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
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
                      const Text('Pricing & Supply Chain', style: AppTextStyles.titleMedium),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      _detailRow('Selling Price', product.sellingPrice.toInr()),
                      _detailRow('Cost Price', product.costPrice.toInr()),
                      _detailRow(
                        'Gross Margin / Unit',
                        '${(product.sellingPrice - product.costPrice).toInr()} (${((product.sellingPrice - product.costPrice) / (product.sellingPrice > 0 ? product.sellingPrice : 1) * 100).toStringAsFixed(1)}%)',
                      ),
                      _detailRow('Supplier Delivery Days', '${product.supplierDeliveryDays} days'),
                      _detailRow(
                        'Expiry Date',
                        product.expiryDate != null
                            ? DateFormat('d MMMM yyyy').format(product.expiryDate!)
                            : 'No Expiry (Non-perishable)',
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
                  const Text('Stock Movement Ledger', style: AppTextStyles.titleMedium),
                  movementsAsync.when(
                    data: (list) => Text(
                      '${list.length} movements',
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              movementsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: CircularProgressIndicator(color: AppColors.primaryGreen),
                  ),
                ),
                error: (err, _) => Center(child: Text('Error loading history: $err')),
                data: (movements) {
                  if (movements.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Center(
                          child: Text(
                            'No stock movements recorded yet for this product.',
                            style: AppTextStyles.bodyMedium,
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
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final m = movements[index];
                        final isAddition = m.quantityChange > 0;
                        final isDeduction = m.quantityChange < 0;

                        IconData icon;
                        Color iconColor;
                        Color iconBg;

                        if (m.type == 'purchase') {
                          icon = Icons.add_circle_outline_rounded;
                          iconColor = AppColors.successGreen;
                          iconBg = AppColors.surfaceGreenContainer;
                        } else if (m.type == 'sale') {
                          icon = Icons.shopping_cart_outlined;
                          iconColor = AppColors.secondary;
                          iconBg = AppColors.surfaceLightGreen;
                        } else {
                          // manual
                          icon = Icons.edit_note_rounded;
                          iconColor = AppColors.warningOrange;
                          iconBg = AppColors.warningOrangeLight;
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
                                      ? AppColors.successGreen
                                      : (isDeduction ? AppColors.alertRed : AppColors.textPrimary),
                                ),
                              ),
                              Text(
                                'Stock after: ${m.stockAfter}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text(
                                m.note ?? m.type.toUpperCase(),
                                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textPrimary),
                              ),
                              Text(
                                '$formattedTime • Type: ${m.type}',
                                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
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
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'Expired',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black87),
        ),
      );
    }
    if (isExpiring) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.warningOrangeLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.warningOrange),
        ),
        child: Text(
          'Expiring in $daysUntilExp days',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.warningOrange),
        ),
      );
    }
    if (isLowStock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.alertRedLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.alertRed),
        ),
        child: const Text(
          'Low stock',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.alertRed),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceGreenContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'Healthy Stock',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
      ),
    );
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
