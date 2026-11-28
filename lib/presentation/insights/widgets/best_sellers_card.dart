import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/analytics_models.dart';
import '../../../domain/services/domain_providers.dart';
import 'voice_explain_button.dart';

class BestSellersCard extends ConsumerWidget {
  const BestSellersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bestSellersAsync = ref.watch(bestSellersInsightsProvider);
    final byRevenue = ref.watch(insightsBestSellerByRevenueProvider);
    final selectedDays = ref.watch(insightsBestSellerDaysProvider);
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
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFFFFA000),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Best Sellers',
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        'Top 5 ranking products',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                bestSellersAsync.maybeWhen(
                  data: (items) {
                    final speech = analytics.bestSellersExplanation(
                      items,
                      byRevenue: byRevenue,
                      days: selectedDays,
                    );
                    return VoiceExplainButton(
                      cardId: 'card_best_sellers',
                      textToSpeak: speech,
                      tooltip: 'Explain best sellers',
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Toggle Units vs Revenue
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceCardAlt,
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.all(3),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        if (byRevenue) {
                          ref
                              .read(insightsBestSellerByRevenueProvider.notifier)
                              .setByRevenue(false);
                        }
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: !byRevenue ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: !byRevenue
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'By Units',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: !byRevenue
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: !byRevenue
                                ? AppColors.primaryGreen
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        if (!byRevenue) {
                          ref
                              .read(insightsBestSellerByRevenueProvider.notifier)
                              .setByRevenue(true);
                        }
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: byRevenue ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: byRevenue
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'By Revenue',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: byRevenue
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: byRevenue
                                ? AppColors.primaryGreen
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Horizontal Bars list
            bestSellersAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 20.0),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text('Error: $err', style: const TextStyle(color: AppColors.alertRed)),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: Center(child: Text('No sales in selected period.')),
                  );
                }

                final maxVal = items.fold<double>(
                  0.0,
                  (m, it) => math.max(m, byRevenue ? it.revenue : it.unitsSold),
                );

                return Column(
                  children: [
                    for (int i = 0; i < items.length; i++)
                      _buildBarItem(items[i], i + 1, maxVal, byRevenue),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarItem(
    BestSellerItem item,
    int rank,
    double maxVal,
    bool byRevenue,
  ) {
    final value = byRevenue ? item.revenue : item.unitsSold;
    final ratio = maxVal > 0 ? (value / maxVal).clamp(0.05, 1.0) : 0.05;
    final displayValue = byRevenue
        ? formatRupees(item.revenue)
        : '${item.unitsSold.toInt()} ${item.product.unit}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: rank <= 3
                          ? AppColors.surfaceGreenContainer
                          : AppColors.surfaceCardAlt,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$rank',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: rank <= 3
                            ? AppColors.primaryGreen
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.product.name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Text(
                displayValue,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Horizontal Bar Container
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 8,
              width: double.infinity,
              color: AppColors.surfaceCardAlt,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: ratio,
                child: Container(
                  decoration: BoxDecoration(
                    color: rank == 1
                        ? AppColors.primaryGreen
                        : AppColors.primaryGreen.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
