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
import '../common/common.dart';
import 'orders_providers.dart';

/// Redesigned Draft Detail Screen (Section 3):
/// - Gradient hero: localized Order #X, status chip, big estimated total, item count and created date
/// - Horizontal progress stepper: Draft -> Approved -> Received (discarded shown as cancelled state)
/// - Item cards: product name (2 lines max), stock row ("current / safety" + thin progress bar),
///   delivery days & daily average chips, localized reason, rounded quantity stepper (confirm on 0), line cost
/// - Read-only when status is approved, received, or discarded
/// - Sticky bottom action bar with large primary pill button & outlined secondary button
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

  String _localizedStatus(BuildContext context, String status) {
    switch (status.toLowerCase()) {
      case 'draft':
        return context.l10n.draftStatusDraft;
      case 'approved':
        return context.l10n.draftStatusApproved;
      case 'received':
        return context.l10n.draftStatusReceived;
      case 'discarded':
        return context.l10n.draftStatusDiscarded;
      default:
        return status.toUpperCase();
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

  void _promptRemoveItem(PurchaseDraftItemDetail itemDetail) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.removeItemConfirmTitle),
        content: Text(
          '${itemDetail.product.name}\n\n${context.l10n.removeItemConfirmMessage}',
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
              await service.removeItem(itemDetail.item.id);
              ref.invalidate(purchaseDraftDetailProvider(widget.draftId));
              ref.invalidate(allPurchaseDraftsProvider);
            },
            child: Text(
              context.l10n.delete,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(purchaseDraftDetailProvider(widget.draftId));
    final draftService = ref.read(purchaseDraftServiceProvider);
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    return Scaffold(
      body: detailAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (detail) {
          if (detail == null) {
            return Center(child: Text(l10n.draftNotFound));
          }

          final status = detail.draft.status.toLowerCase();
          final isDraft = status == 'draft';
          final isApproved = status == 'approved';
          final isReceived = status == 'received';
          final isDiscarded = status == 'discarded';

          final formattedDate = AppDateFormatter.formatDateTime(
            detail.draft.createdAt,
            language: context.appLanguage,
          );

          final statusColor = _getStatusColor(context, detail.draft.status);
          final statusLabel = _localizedStatus(context, detail.draft.status);

          return Column(
            children: [
              // 1. GRADIENT HERO HEADER WITH ORDER NUMBER, STATUS & TOTAL
              _buildHeroHeader(
                context,
                detail,
                formattedDate,
                statusLabel,
                statusColor,
              ),

              // 2. HORIZONTAL STEPPER
              _buildProgressStepper(context, status),

              // Status Helper Banner (if Approved or Received)
              if (isApproved)
                Container(
                  color: semantics.infoContainer.withValues(alpha: 0.6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: semantics.info),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.orderApprovedHint,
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
                  color: semantics.successContainer.withValues(alpha: 0.6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline,
                          size: 16, color: semantics.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.stockArrivedSimulation,
                          style: TextStyle(
                            fontSize: 12,
                            color: semantics.onSuccessContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // 3. ITEM CARDS LIST
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: detail.items.length,
                  itemBuilder: (ctx, i) {
                    final itemDetail = detail.items[i];
                    return _buildItemCard(
                      ctx,
                      itemDetail,
                      isDraft,
                      draftService,
                    );
                  },
                ),
              ),

              // 4. STICKY BOTTOM ACTION BAR
              _buildBottomActionBar(
                context,
                detail,
                isDraft,
                isApproved,
                isReceived,
                isDiscarded,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroHeader(
    BuildContext context,
    PurchaseDraftWithItems detail,
    String formattedDate,
    String statusLabel,
    Color statusColor,
  ) {
    final topPadding = MediaQuery.of(context).padding.top;
    final l10n = context.l10n;

    return Container(
      decoration: BoxDecoration(
        gradient: HeroGradient.of(context),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppRadii.hero),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        topPadding + AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Back button & Order #X title & Status chip
          Row(
            children: [
              CircleIconButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
                backgroundColor: Colors.white.withValues(alpha: 0.15),
                iconColor: Colors.white,
                size: 38,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.orderNumberTitle(detail.draft.id),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      formattedDate,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Estimated total & Item count row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.estTotal,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatRupees(detail.totalEstimatedCost),
                    style: AppTextStyles.displayLarge.copyWith(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Text(
                  l10n.itemsCount(detail.itemCount),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressStepper(BuildContext context, String status) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final isDiscarded = status == 'discarded';

    int currentStep = 0;
    if (status == 'approved') currentStep = 1;
    if (status == 'received') currentStep = 2;

    final steps = [
      context.l10n.draftStatusDraft,
      context.l10n.draftStatusApproved,
      context.l10n.draftStatusReceived,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.35),
        border: Border(
          bottom: BorderSide(
            color: colors.outline.withValues(alpha: 0.12),
          ),
        ),
      ),
      child: isDiscarded
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cancel_rounded, size: 16, color: colors.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(
                  context.l10n.draftStatusDiscarded,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            )
          : Row(
              children: [
                for (int i = 0; i < steps.length; i++) ...[
                  if (i > 0)
                    Expanded(
                      child: Container(
                        height: 2.5,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        color: i <= currentStep
                            ? colors.primary
                            : colors.outline.withValues(alpha: 0.20),
                      ),
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i <= currentStep
                              ? (i == 2
                                  ? semantics.success
                                  : colors.primary)
                              : colors.surfaceContainerHighest,
                        ),
                        alignment: Alignment.center,
                        child: i < currentStep
                            ? const Icon(Icons.check, size: 12, color: Colors.white)
                            : Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: i <= currentStep
                                      ? Colors.white
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        steps[i],
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: i == currentStep
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: i <= currentStep
                              ? colors.onSurface
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildItemCard(
    BuildContext context,
    PurchaseDraftItemDetail itemDetail,
    bool isDraft,
    PurchaseDraftService draftService,
  ) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final product = itemDetail.product;
    final item = itemDetail.item;

    final safetyStock = product.safetyStock;
    final ratio = safetyStock > 0
        ? (product.stock / safetyStock).clamp(0.0, 1.0)
        : 1.0;

    final progressColor = ratio >= 1.0
        ? semantics.success
        : (ratio >= 0.5 ? semantics.warning : semantics.error);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Product Name & Line Cost
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  formatRupees(itemDetail.lineTotal),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: colors.primary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Stock row with progress bar: current stock / safety stock
            Row(
              children: [
                Text(
                  '${context.l10n.currentStock}: ${product.stock.toInt()} / ${safetyStock.toInt()} ${context.formatUnit(product.unit)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    child: Container(
                      height: 5,
                      color: colors.surfaceContainerHighest,
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: ratio,
                        child: Container(color: progressColor),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Delivery days & daily average chips
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    '${itemDetail.deliveryDays} ${context.l10n.daysSuffix}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    '${context.l10n.avgPerDay}: ${itemDetail.dailyAverageSales.toStringAsFixed(1)}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Localized reason text
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                itemDetail.suggestionReason,
                style: TextStyle(
                  fontSize: 11.5,
                  color: colors.onSurfaceVariant,
                  height: 1.3,
                ),
              ),
            ),

            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: colors.outline.withValues(alpha: 0.12),
            ),
            const SizedBox(height: 10),

            // Stepper row (or read-only indicator)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '₹${item.unitCost.toStringAsFixed(0)} / ${context.formatUnit(product.unit)}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (isDraft)
                  Container(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleIconButton(
                          icon: Icons.remove_rounded,
                          size: 30,
                          iconSize: 16,
                          backgroundColor: Colors.transparent,
                          onTap: () async {
                            if (item.quantity <= 1.0) {
                              _promptRemoveItem(itemDetail);
                            } else {
                              await draftService.editItemQuantity(
                                item.id,
                                item.quantity - 1.0,
                              );
                              ref.invalidate(
                                purchaseDraftDetailProvider(widget.draftId),
                              );
                            }
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '${item.quantity.toInt()} ${context.formatUnit(product.unit)}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        CircleIconButton(
                          icon: Icons.add_rounded,
                          size: 30,
                          iconSize: 16,
                          backgroundColor: Colors.transparent,
                          iconColor: colors.primary,
                          onTap: () async {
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
                    ),
                  )
                else
                  Text(
                    '${item.quantity.toInt()} ${context.formatUnit(product.unit)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActionBar(
    BuildContext context,
    PurchaseDraftWithItems detail,
    bool isDraft,
    bool isApproved,
    bool isReceived,
    bool isDiscarded,
  ) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(
          top: BorderSide(
            color: colors.outline.withValues(alpha: 0.15),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      child: isDraft
          ? Row(
              children: [
                Expanded(
                  child: PressableScale(
                    onTap: () => _confirmDiscard(detail),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: semantics.error.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        l10n.discard,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: semantics.error,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: PressableScale(
                    onTap: () => _confirmApprove(detail),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: HeroGradient.of(context),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        boxShadow: [
                          BoxShadow(
                            color: colors.primary.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        l10n.approveDraftButton,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : isApproved
              ? PressableScale(
                  onTap: () => _confirmMarkReceived(detail),
                  child: Container(
                    height: 50,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: HeroGradient.of(context),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primary.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.inventory_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            l10n.markReceivedSimulate,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Center(
                  child: Text(
                    isReceived
                        ? l10n.stockArrivedSimulation
                        : l10n.draftStatusDiscarded,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
    );
  }
}
