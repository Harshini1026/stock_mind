import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_display_formatters.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/analytics/category_sales_helper.dart';
import '../../../domain/services/domain_providers.dart';
import '../../common/common.dart';
import 'voice_explain_button.dart';

/// Donut chart displaying sales breakdown by product category.
/// - Uses `fl_chart` PieChart with center hole
/// - Grand total revenue centered in the hole
/// - Legend with colored badges, category name, and percentages
/// - Empty state when no sales are recorded in the selected period
/// - Includes VoiceExplainButton
class CategorySalesDonutCard extends ConsumerWidget {
  const CategorySalesDonutCard({super.key});

  static const List<Color> _palette = [
    Color(0xFF1B3554), // Navy
    Color(0xFF3F6593), // Deep blue
    Color(0xFF5B86B6), // Mid blue
    Color(0xFF80AAD3), // Light blue
    Color(0xFF38BDF8), // Sky bright
    Color(0xFF10B981), // Emerald
    Color(0xFFF59E0B), // Amber
    Color(0xFF8B5CF6), // Purple
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sharesAsync = ref.watch(categorySalesSharesProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.l10n;
    final selectedDays = ref.watch(insightsBestSellerDaysProvider);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              IconBadge(
                icon: Icons.pie_chart_rounded,
                color: colors.primary,
                backgroundColor: colors.primary.withValues(alpha: 0.12),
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
                      l10n.salesByCategoryTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.totalSalesPeriod(selectedDays),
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
              sharesAsync.maybeWhen(
                data: (shares) {
                  if (shares.isEmpty) return const SizedBox.shrink();
                  final explanation = _generateExplanation(context, shares);
                  return VoiceExplainButton(
                    cardId: 'card_category_sales',
                    textToSpeak: explanation,
                    tooltip: l10n.readAloud,
                  );
                },
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Content
          sharesAsync.when(
            loading: () => const SizedBox(
              height: 180,
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(12.0),
              child: Text(
                'Error: $err',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
            data: (shares) {
              if (shares.isEmpty) {
                return SizedBox(
                  height: 120,
                  child: Center(
                    child: Text(
                      l10n.noSalesInPeriod,
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ),
                );
              }

              final totalRevenue = shares.fold<double>(
                0.0,
                (sum, item) => sum + item.totalRevenue,
              );

              return Column(
                children: [
                  // Donut Chart with centered total
                  SizedBox(
                    height: 180,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 3,
                            centerSpaceRadius: 52,
                            sections: List.generate(shares.length, (i) {
                              final share = shares[i];
                              final color = _palette[i % _palette.length];
                              return PieChartSectionData(
                                color: color,
                                value: share.totalRevenue,
                                title: '',
                                radius: 22,
                              );
                            }),
                          ),
                        ),
                        // Center text
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.total,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatRupees(totalRevenue),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Category legend rows
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: shares.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = shares[index];
                      final color = _palette[index % _palette.length];
                      final localizedCat =
                          context.formatCategory(item.category);

                      return Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              localizedCat,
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
                          Text(
                            formatRupees(item.totalRevenue),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius:
                                  BorderRadius.circular(AppRadii.pill),
                            ),
                            child: Text(
                              '${item.percentage.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: color,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String _generateExplanation(
    BuildContext context,
    List<CategorySalesShare> shares,
  ) {
    if (shares.isEmpty) return '';
    final top = shares.first;
    final localizedTopCat = context.formatCategory(top.category);
    final topPercent = top.percentage.toStringAsFixed(0);

    if (context.appLanguage == AppLanguage.tamil) {
      return '$localizedTopCat பிரிவு $topPercent சதவீத விற்பனையுடன் முன்னிலையில் உள்ளது.';
    }
    return '$localizedTopCat leads the sales contribution with $topPercent percent.';
  }
}
