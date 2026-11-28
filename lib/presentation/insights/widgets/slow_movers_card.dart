import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/discount_models.dart';
import '../../../domain/services/domain_providers.dart';
import 'voice_explain_button.dart';

class SlowMoversCard extends ConsumerWidget {
  const SlowMoversCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discountSummaryAsync = ref.watch(slowMoverDiscountsProvider);
    final analytics = ref.watch(analyticsServiceProvider);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.timelapse_rounded,
                    color: Colors.deepOrange,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Slow Movers & Discounts',
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        'Weekly sales < 10% of stock',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                discountSummaryAsync.maybeWhen(
                  data: (summary) {
                    final speech = analytics.slowMoversSectionExplanation(summary);
                    return VoiceExplainButton(
                      cardId: 'card_slow_movers',
                      textToSpeak: speech,
                      tooltip: 'Explain slow movers',
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            discountSummaryAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 20.0),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text('Error: $err', style: const TextStyle(color: AppColors.alertRed)),
              ),
              data: (summary) {
                if (summary.items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Center(
                      child: Text(
                        'All products moving normally. No dead stock identified.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCardAlt,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${summary.items.length} slow moving items',
                            style: AppTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Locked: ${formatRupees(summary.totalValueLocked)}',
                            style: AppTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.deepOrange,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (int i = 0; i < summary.items.length; i++) ...[
                      if (i > 0) const Divider(height: 20),
                      _buildSlowMoverItem(summary.items[i]),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlowMoverItem(SlowMoverDiscount item) {
    final p = item.product;
    final isSafe = item.isSafe;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                p.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isSafe
                    ? AppColors.surfaceGreenContainer
                    : const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isSafe ? 'Safe 5% Discount' : 'Discount venaam, margin kammi',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSafe ? AppColors.primaryGreen : Colors.orange.shade800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Metrics row: Stock, Weekly Sales, Locked
        Row(
          children: [
            Text(
              'Stock: ${p.stock.toInt()} ${p.unit} • Weekly Sold: ${item.profitPerUnitBefore > 0 ? (item.stockValueLocked / item.costPrice > 0 ? '' : '') : ''}',
              style: AppTextStyles.bodySmall,
            ),
            Text(
              'Locked: ${formatRupees(item.stockValueLocked)}',
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // 5% Discount Analysis Text (Exact requirement from prompt)
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surfaceCardAlt,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSafe
                  ? AppColors.primaryGreen.withValues(alpha: 0.2)
                  : Colors.orange.withValues(alpha: 0.2),
            ),
          ),
          child: isSafe
              ? Text(
                  '5% discount: price ₹${item.currentPrice.toInt()} to ₹${item.discountedPrice.toInt()}, '
                  'profit per unit ₹${item.profitPerUnitBefore.toInt()} to ₹${item.profitPerUnitAfter.toInt()}, '
                  'margin ${item.marginPercentBefore.toStringAsFixed(0)}% to ${item.marginPercentAfter.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                    height: 1.3,
                  ),
                )
              : Text(
                  'Discount venaam, margin kammi. Margin ${item.marginPercentBefore.toStringAsFixed(1)}% '
                  'irundha 5% discount potta break-even ${item.breakEvenDiscountPercent.toStringAsFixed(1)}%-ku keezha pogum.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange.shade900,
                    height: 1.3,
                  ),
                ),
        ),
      ],
    );
  }
}
