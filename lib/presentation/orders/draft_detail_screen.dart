import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/app_display_formatters.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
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
  Color _getStatusColor(BuildContext context, String status) {
    final semantics = context.semanticColors;
    final colors = Theme.of(context).colorScheme;
    switch (status.toLowerCase()) {
      case 'draft':
        return semantics.warning;
      case 'approved':
        return semantics.info;
      case 'received':
        return semantics.success;
      case 'discarded':
        return colors.onSurfaceVariant;
      default:
        return colors.onSurfaceVariant;
    }
  }

  Color _getStatusBgColor(BuildContext context, String status) {
    final semantics = context.semanticColors;
    final colors = Theme.of(context).colorScheme;
    switch (status.toLowerCase()) {
      case 'draft':
        return semantics.warningContainer;
      case 'approved':
        return semantics.infoContainer;
      case 'received':
        return semantics.successContainer;
      case 'discarded':
        return colors.surfaceContainerHigh;
      default:
        return colors.surfaceContainerHigh;
    }
  }

  void _confirmApprove(PurchaseDraftWithItems detail) {
    final colors = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.approveDraftTitle),
        content: Text(
          context.appLanguage == AppLanguage.tamil
              ? 'கொள்முதல் வரைவு #${detail.draft.id} (${detail.itemCount} பொருட்கள், ${formatRupees(detail.totalEstimatedCost)}) உறுதிசெய்யலாமா?'
              : 'Approve purchase draft #${detail.draft.id} for ${detail.itemCount} items (${formatRupees(detail.totalEstimatedCost)})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.cancel),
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
                SnackBar(
                  content: Text(context.l10n.approveDraftSuccess),
                  backgroundColor: colors.primary,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
            ),
            child: Text(context.l10n.approve),
          ),
        ],
      ),
    );
  }

  void _confirmDiscard(PurchaseDraftWithItems detail) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.discardDraftTitle),
        content: Text(
          context.appLanguage == AppLanguage.tamil
              ? 'வரைவு #${detail.draft.id}-ஐ நீக்க விரும்புகிறீர்களா?'
              : 'Are you sure you want to discard draft #${detail.draft.id}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.cancel),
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
                SnackBar(
                  content: Text(context.l10n.discardDraftSuccess),
                  backgroundColor: colors.onSurfaceVariant,
                ),
              );
            },
            child: Text(
              context.l10n.discard,
              style: TextStyle(color: semantics.error),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmMarkReceived(PurchaseDraftWithItems detail) {
    final colors = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.markOrderReceivedTitle),
        content: Text(
          context.appLanguage == AppLanguage.tamil
              ? 'சரக்கு வரவு வைத்தல்:\nஇந்த ஆர்டரில் உள்ள அனைத்து பொருட்களும் உங்கள் ஸ்டாக்கில் உடனடியாக சேர்க்கப்படும்.'
              : 'Stock Arriving Simulation:\nAll item quantities in this order will be added to your live inventory stock immediately.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.cancel),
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
                SnackBar(
                  content: Text(context.l10n.markOrderReceivedSuccess),
                  backgroundColor: colors.primary,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
            ),
            child: Text(context.l10n.confirmReceived),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(purchaseDraftDetailProvider(widget.draftId));
    final draftService = ref.read(purchaseDraftServiceProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.purchaseDraftTitle(widget.draftId),
          style: AppTextStyles.titleMedium,
        ),
        elevation: 0,
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (detail) {
          if (detail == null) {
            return Center(child: Text(context.l10n.draftNotFound));
          }

          final status = detail.draft.status;
          final isDraft = status == 'draft';
          final isApproved = status == 'approved';
          final isReceived = status == 'received';

          final formattedDate = AppDateFormatter.formatDateTime(
            detail.draft.createdAt,
            language: context.appLanguage,
          );

          return Column(
            children: [
              // Header Card
              Container(
                color: colors.surface,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Created: $formattedDate',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusBgColor(context, status),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _getStatusColor(context, status),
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
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (isApproved)
                Container(
                  color: semantics.infoContainer,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: semantics.onInfoContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.orderApprovedHint,
                          style: TextStyle(
                            fontSize: 12,
                            color: semantics.onInfoContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (isReceived)
                Container(
                  color: semantics.successContainer,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: semantics.onSuccessContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.stockArrivedSimulation,
                          style: TextStyle(
                            fontSize: 12,
                            color: semantics.onSuccessContainer,
                          ),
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
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.outline.withValues(alpha: 0.3),
                        ),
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
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: colors.onSurface,
                                  ),
                                ),
                              ),
                              Text(
                                formatRupees(itemDetail.lineTotal),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: colors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Current stock & delivery days
                          Text(
                            context.appLanguage == AppLanguage.tamil
                                ? 'இருப்பு: ${product.stock.toInt()} ${context.formatUnit(product.unit)} • சராசரி: ${itemDetail.dailyAverageSales.toStringAsFixed(1)} • டெலிவரி: ${itemDetail.deliveryDays} நாள்'
                                : 'Stock: ${product.stock.toInt()} ${context.formatUnit(product.unit)} • Daily: ${itemDetail.dailyAverageSales.toStringAsFixed(1)} • Delivery: ${itemDetail.deliveryDays}d',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),

                          // Reorder Reason (Explanation from domain service)
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.lightbulb_outline,
                                  size: 16,
                                  color: semantics.warning,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    itemDetail.suggestionReason,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.onSurfaceVariant,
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
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              if (isDraft)
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.remove_circle_outline,
                                      ),
                                      onPressed: () async {
                                        await draftService.editItemQuantity(
                                          item.id,
                                          item.quantity - 1.0,
                                        );
                                        ref.invalidate(
                                          purchaseDraftDetailProvider(
                                            widget.draftId,
                                          ),
                                        );
                                      },
                                    ),
                                    Text(
                                      '${item.quantity.toInt()} ${product.unit}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: colors.onSurface,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.add_circle_outline,
                                      ),
                                      color: colors.primary,
                                      onPressed: () async {
                                        await draftService.editItemQuantity(
                                          item.id,
                                          item.quantity + 1.0,
                                        );
                                        ref.invalidate(
                                          purchaseDraftDetailProvider(
                                            widget.draftId,
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                )
                              else
                                Text(
                                  'Ordered: ${item.quantity.toInt()} ${product.unit}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: colors.onSurface,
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
                  color: colors.surface,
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
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    foregroundColor: semantics.error,
                                  ),
                                  child: Text(context.l10n.discard),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed: () => _confirmApprove(detail),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colors.primary,
                                    foregroundColor: colors.onPrimary,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text(context.l10n.approveDraftButton),
                                ),
                              ),
                            ],
                          )
                        : SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _confirmMarkReceived(detail),
                              icon: const Icon(Icons.inventory_rounded),
                              label: Text(context.l10n.markReceivedSimulate),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colors.primary,
                                foregroundColor: colors.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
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
