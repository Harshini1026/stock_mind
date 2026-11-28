import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../domain/services/domain_providers.dart';
import '../../domain/services/metrics_service.dart';
import '../../domain/services/purchase_draft_service.dart';
import 'orders_providers.dart';

class DraftDetailScreen extends ConsumerStatefulWidget {
  final int draftId;

  const DraftDetailScreen({super.key, required this.draftId});

  @override
  ConsumerState<DraftDetailScreen> createState() => _DraftDetailScreenState();
}

class _DraftDetailScreenState extends ConsumerState<DraftDetailScreen> {
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'draft':
        return Colors.orange.shade700;
      case 'approved':
        return Colors.blue.shade700;
      case 'received':
        return AppColors.primaryGreen;
      case 'discarded':
        return Colors.grey.shade600;
      default:
        return AppColors.textSecondary;
    }
  }

  Color _getStatusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'draft':
        return Colors.orange.withValues(alpha: 0.12);
      case 'approved':
        return Colors.blue.withValues(alpha: 0.12);
      case 'received':
        return AppColors.surfaceGreenContainer;
      case 'discarded':
        return Colors.grey.withValues(alpha: 0.15);
      default:
        return Colors.grey.shade100;
    }
  }

  void _confirmApprove(PurchaseDraftWithItems detail) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve Draft Order?'),
        content: Text(
          'Approve purchase order #${detail.draft.id} for ${detail.itemCount} items (${formatRupees(detail.totalEstimatedCost)})?\n\nNothing is ordered from external vendors; this approves the restock draft in StockMind.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final service = ref.read(purchaseDraftServiceProvider);
              await service.approve(widget.draftId);
              ref.invalidate(purchaseDraftDetailProvider(widget.draftId));
              ref.invalidate(allPurchaseDraftsProvider);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Order approved! Ready to receive when goods arrive.'),
                  backgroundColor: AppColors.primaryGreen,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  void _confirmDiscard(PurchaseDraftWithItems detail) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard Draft Order?'),
        content: Text(
          'Are you sure you want to discard draft #${detail.draft.id}? This draft will be closed as discarded.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final service = ref.read(purchaseDraftServiceProvider);
              await service.discard(widget.draftId);
              ref.invalidate(purchaseDraftDetailProvider(widget.draftId));
              ref.invalidate(allPurchaseDraftsProvider);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Draft discarded.'),
                  backgroundColor: Colors.grey,
                ),
              );
            },
            child: const Text('Discard', style: TextStyle(color: AppColors.alertRed)),
          ),
        ],
      ),
    );
  }

  void _confirmMarkReceived(PurchaseDraftWithItems detail) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark Order Received?'),
        content: const Text(
          'Stock Arriving Simulation:\nAll item quantities in this order will be added to your live inventory stock immediately.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final service = ref.read(purchaseDraftServiceProvider);
              await service.markReceived(widget.draftId);
              // Invalidate providers
              ref.invalidate(purchaseDraftDetailProvider(widget.draftId));
              ref.invalidate(allPurchaseDraftsProvider);
              ref.invalidate(allProductsStreamProvider);
              ref.invalidate(dashboardMetricsProvider);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Items received! Inventory stocks have been updated.'),
                  backgroundColor: AppColors.primaryGreen,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Received'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(purchaseDraftDetailProvider(widget.draftId));
    final draftService = ref.read(purchaseDraftServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Purchase Draft #${widget.draftId}', style: AppTextStyles.titleMedium),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      backgroundColor: AppColors.surfaceCardAlt,
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (detail) {
          if (detail == null) {
            return const Center(child: Text('Draft not found'));
          }

          final status = detail.draft.status;
          final isDraft = status == 'draft';
          final isApproved = status == 'approved';
          final isReceived = status == 'received';

          final formattedDate =
              DateFormat('dd MMM yyyy, hh:mm a').format(detail.draft.createdAt);

          return Column(
            children: [
              // Header Card
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Created: $formattedDate',
                          style: AppTextStyles.bodySmall,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getStatusBgColor(status),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _getStatusColor(status),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${detail.itemCount} Items to Restock',
                          style: AppTextStyles.titleMedium,
                        ),
                        Text(
                          formatRupees(detail.totalEstimatedCost),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (isApproved)
                Container(
                  color: Colors.blue.withValues(alpha: 0.1),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, size: 18, color: Colors.blue),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Order is approved. When items physically arrive, tap "Mark Received" below.',
                          style: TextStyle(fontSize: 12, color: Colors.blue),
                        ),
                      ),
                    ],
                  ),
                ),

              if (isReceived)
                Container(
                  color: AppColors.surfaceGreenContainer,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle_outline, size: 18, color: AppColors.primaryGreen),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Stock arriving simulation complete: all items added to inventory stock.',
                          style: TextStyle(fontSize: 12, color: AppColors.primaryGreen),
                        ),
                      ),
                    ],
                  ),
                ),

              const Divider(height: 1),

              // Items List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: detail.items.length,
                  itemBuilder: (ctx, i) {
                    final itemDetail = detail.items[i];
                    final product = itemDetail.product;
                    final item = itemDetail.item;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  product.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Text(
                                formatRupees(itemDetail.lineTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Current stock & delivery days
                          Row(
                            children: [
                              Text(
                                'Current: ${product.stock.toInt()} ${product.unit} • Daily Avg: ${itemDetail.dailyAverageSales.toStringAsFixed(1)} • Delivery: ${itemDetail.deliveryDays}d',
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),

                          // Reorder Reason (Tanglish explanation from domain service)
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceCardAlt,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.lightbulb_outline, size: 16, color: Colors.orange),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    itemDetail.suggestionReason,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),

                          // Quantity Stepper or Read-only Display
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Cost: ₹${item.unitCost.toStringAsFixed(0)} / ${product.unit}',
                                style: AppTextStyles.bodySmall,
                              ),
                              if (isDraft)
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline),
                                      onPressed: () async {
                                        await draftService.editItemQuantity(
                                          item.id,
                                          item.quantity - 1.0,
                                        );
                                        ref.invalidate(
                                          purchaseDraftDetailProvider(widget.draftId),
                                        );
                                      },
                                    ),
                                    Text(
                                      '${item.quantity.toInt()} ${product.unit}',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline),
                                      color: AppColors.primaryGreen,
                                      onPressed: () async {
                                        await draftService.editItemQuantity(
                                          item.id,
                                          item.quantity + 1.0,
                                        );
                                        ref.invalidate(
                                          purchaseDraftDetailProvider(widget.draftId),
                                        );
                                      },
                                    ),
                                  ],
                                )
                              else
                                Text(
                                  'Ordered: ${item.quantity.toInt()} ${product.unit}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Bottom Actions Bar
              if (isDraft || isApproved)
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(16),
                  child: SafeArea(
                    top: false,
                    child: isDraft
                        ? Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _confirmDiscard(detail),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    foregroundColor: AppColors.alertRed,
                                  ),
                                  child: const Text('Discard'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed: () => _confirmApprove(detail),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryGreen,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Text('Approve Draft'),
                                ),
                              ),
                            ],
                          )
                        : SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _confirmMarkReceived(detail),
                              icon: const Icon(Icons.inventory_rounded),
                              label: const Text('Mark Received (Simulate Arrival)'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryGreen,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
