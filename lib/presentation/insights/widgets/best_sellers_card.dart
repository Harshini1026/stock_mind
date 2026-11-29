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
import '../../common/common.dart';
import 'voice_explain_button.dart';

/// Redesigned Best Sellers Card (Section 5):
/// - AppCard with clean surface and soft shadow
/// - IconBadge (trophy / emoji_events)
/// - Ranked list with rank badges (#1, #2, #3...)
/// - Thin progress bar per product proportional to top seller
/// - Amount & localized units
/// - Units vs Revenue pill toggle
/// - VoiceExplainButton integration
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

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              IconBadge(
                icon: Icons.emoji_events_rounded,
                color: semantics.warning,
                backgroundColor: semantics.warning.withValues(alpha: 0.14),
                size: 40,
                iconSize: 22,
                radius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.bestSellersCardTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.bestSellersCardSubtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

          const SizedBox(height: 14),

          // Toggle Units vs Revenue
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                Expanded(
                  child: PressableScale(
                    onTap: () {
                      if (byRevenue) {
                        ref
                            .read(insightsBestSellerByRevenueProvider.notifier)
                            .setByRevenue(false);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: !byRevenue ? colors.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        boxShadow: !byRevenue
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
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
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: !byRevenue
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PressableScale(
                    onTap: () {
                      if (!byRevenue) {
                        ref
                            .read(insightsBestSellerByRevenueProvider.notifier)
                            .setByRevenue(true);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: byRevenue ? colors.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        boxShadow: byRevenue
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                )
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        context.l10n.byRevenue,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              byRevenue ? FontWeight.w800 : FontWeight.w500,
                          color: byRevenue
                              ? colors.primary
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

          // Ranked List
          bestSellersAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24.0),
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(12.0),
              child: Text(
                'Error: $err',
                style: TextStyle(color: semantics.error),
              ),
            ),
            data: (items) {
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20.0),
                  child: Center(
                    child: Text(
                      context.l10n.noSalesInPeriod,
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ),
                );
              }

              final maxVal = items.fold<double>(
                0.0,
                (m, it) => math.max(m, byRevenue ? it.revenue : it.unitsSold),
              );

              return Column(
                children: [
                  for (int i = 0; i < items.length; i++)
                    _buildBarItem(
                      context,
                      items[i],
                      i + 1,
                      maxVal,
                      byRevenue,
                    ),
                ],
              );
            },
          ),
        ],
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
    final ratio = maxVal > 0 ? (value / maxVal).clamp(0.04, 1.0) : 0.04;
    final displayValue = byRevenue
        ? formatRupees(item.revenue)
        : '${item.unitsSold.toInt()} ${context.formatUnit(item.product.unit)}';

    final isTop3 = rank <= 3;
    final badgeBg = isTop3
        ? colors.primary.withValues(alpha: 0.12)
        : colors.surfaceContainerHighest;
    final badgeFg = isTop3 ? colors.primary : colors.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$rank',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: badgeFg,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: Text(
                  item.product.name,
                  style: TextStyle(
                    fontSize: 13.5,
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
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Horizontal progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: Container(
              height: 6,
              width: double.infinity,
              color: colors.surfaceContainerHighest.withValues(alpha: 0.6),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: ratio,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: rank == 1
                          ? [colors.primary, const Color(0xFF38BDF8)]
                          : [
                              colors.primary.withValues(alpha: 0.8),
                              colors.primary.withValues(alpha: 0.5),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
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
