import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_display_formatters.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../../domain/assistant/l10n/assistant_strings.dart';
import '../../../core/theme/theme.dart';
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

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline.withValues(alpha: 0.3)),
      ),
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
                    color: semantics.warningContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: semantics.warning,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.bestSellersCardTitle,
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        context.l10n.bestSellersCardSubtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                bestSellersAsync.maybeWhen(
                  data: (items) {
                    final speech = AssistantStrings.bestSellersExplanation(
                      items.length,
                      selectedDays,
                    );
                    return VoiceExplainButton(
                      cardId: 'card_best_sellers',
                      textToSpeak: speech,
                      tooltip: context.l10n.readAloud,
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
                color: colors.surfaceContainer,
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
                          color: !byRevenue ? colors.primaryContainer : null,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: !byRevenue
                              ? [
                                  BoxShadow(
                                    color: colors.shadow.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          context.l10n.byUnits,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: !byRevenue
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: !byRevenue
                                ? colors.onPrimaryContainer
                                : colors.onSurfaceVariant,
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
                          color: byRevenue ? colors.primaryContainer : null,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: byRevenue
                              ? [
                                  BoxShadow(
                                    color: colors.shadow.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          context.l10n.byRevenue,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: byRevenue
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: byRevenue
                                ? colors.onPrimaryContainer
                                : colors.onSurfaceVariant,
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
                child: Text('Error: $err', style: TextStyle(color: semantics.error)),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Center(child: Text(context.l10n.noSalesInPeriod)),
                  );
                }

                final maxVal = items.fold<double>(
                  0.0,
                  (m, it) => math.max(m, byRevenue ? it.revenue : it.unitsSold),
                );

                return Column(
                  children: [
                    for (int i = 0; i < items.length; i++)
                      _buildBarItem(context, items[i], i + 1, maxVal, byRevenue),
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
    BuildContext context,
    BestSellerItem item,
    int rank,
    double maxVal,
    bool byRevenue,
  ) {
    final colors = Theme.of(context).colorScheme;
    final value = byRevenue ? item.revenue : item.unitsSold;
    final ratio = maxVal > 0 ? (value / maxVal).clamp(0.05, 1.0) : 0.05;
    final displayValue = byRevenue
        ? formatRupees(item.revenue)
        : '${item.unitsSold.toInt()} ${context.formatUnit(item.product.unit)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: rank <= 3
                      ? colors.primaryContainer
                      : colors.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$rank',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: rank <= 3
                        ? colors.onPrimaryContainer
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: Text(
                  item.product.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                child: Text(
                  displayValue,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
              color: colors.surfaceContainerHigh,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: ratio,
                child: Container(
                  decoration: BoxDecoration(
                    color: rank == 1
                        ? colors.primary
                        : colors.secondary,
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
