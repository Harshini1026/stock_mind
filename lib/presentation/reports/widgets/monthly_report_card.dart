import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_date_formatter.dart';
import '../../../../core/l10n/app_display_formatters.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/assistant/l10n/assistant_strings.dart';
import '../../../domain/models/analytics_models.dart';
import '../../../domain/services/domain_providers.dart';
import '../../common/common.dart';
import '../reports_providers.dart';

/// Redesigned Monthly Report View (Section 4):
/// - Hero Profit Card (navy gradient) with Estimated profit, localized Profit/Loss, accent chip, read aloud
/// - 2x2 grid of tinted tiles: Revenue, Product cost, Expenses, and vs Previous Month comparison chip
/// - Breakdown card: donut chart (fl_chart PieChart)
/// - Top 5 products: ranked list with rank badges (#1..#5) and thin progress bars
/// - Expense breakdown by category: rows with category icon badge, thin progress bar, amount and %
/// - Localized summary sentence in light info card
class MonthlyReportCard extends ConsumerWidget {
  final MonthlyReportResult report;

  const MonthlyReportCard({super.key, required this.report});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;
    final voiceState = ref.watch(reportsVoiceNotifierProvider);
    final comparisonAsync = ref.watch(salesComparisonProvider);

    final reportKey = 'monthly_${report.year}_${report.month}';
    final isSpeaking =
        voiceState.isSpeaking && voiceState.activeReportId == reportKey;

    final isProfitPositive = report.estimatedProfit >= 0;
    final formattedProfit = CurrencyFormatter.format(report.estimatedProfit);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. HERO PROFIT CARD (NAVY GRADIENT)
        Container(
          decoration: BoxDecoration(
            gradient: HeroGradient.of(context),
            borderRadius: BorderRadius.circular(AppRadii.card),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Label & Read Aloud circular button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.statEstimatedProfit,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppDateFormatter.formatMonthYear(
                          DateTime(report.year, report.month, 1),
                          language: l10n.language,
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                  CircleIconButton(
                    icon: isSpeaking
                        ? Icons.volume_up_rounded
                        : Icons.volume_up_outlined,
                    backgroundColor: isSpeaking
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.18),
                    iconColor: isSpeaking ? AppColors.navy : Colors.white,
                    size: 40,
                    iconSize: 20,
                    onTap: () {
                      if (voiceState.isMuted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Assistant is muted. Unmute in Assistant tab to hear voice explanations.',
                            ),
                            duration: Duration(seconds: 2),
                          ),
                        );
                        return;
                      }
                      if (isSpeaking) {
                        ref
                            .read(reportsVoiceNotifierProvider.notifier)
                            .stop();
                        return;
                      }
                      final localizedSpeech =
                          AssistantStrings.monthlyReportExplanation(
                            _monthName(report.month),
                            report.year,
                            report.revenue.toInt(),
                            report.cogs.toInt(),
                            report.expensesTotal.toInt(),
                            report.estimatedProfit.toInt(),
                          );

                      ref
                          .read(reportsVoiceNotifierProvider.notifier)
                          .speakReport(reportKey, localizedSpeech);
                    },
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Large Profit Amount + Tag Chip (Profit / Loss)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      formattedProfit,
                      style: AppTextStyles.displayLarge.copyWith(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isProfitPositive
                          ? const Color(0xFF10B981).withValues(alpha: 0.25)
                          : const Color(0xFFEF4444).withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(
                        color: isProfitPositive
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFFFCA5A5),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      isProfitPositive ? l10n.profitWord : l10n.lossWord,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isProfitPositive
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFFFCA5A5),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // 2. 2x2 GRID OF TINTED TILES: Revenue, Product cost, Expenses, vs Last Month
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.55,
          children: [
            _MetricTile(
              label: l10n.revenue,
              value: CurrencyFormatter.format(report.revenue),
              icon: Icons.payments_rounded,
              iconColor: const Color(0xFF38BDF8),
            ),
            _MetricTile(
              label: l10n.cogs,
              value: CurrencyFormatter.format(report.cogs),
              icon: Icons.inventory_2_rounded,
              iconColor: const Color(0xFF818CF8),
            ),
            _MetricTile(
              label: l10n.expenses,
              value: CurrencyFormatter.format(report.expensesTotal),
              icon: Icons.receipt_long_rounded,
              iconColor: semantics.warning,
            ),
            // Comparison chip tile
            comparisonAsync.maybeWhen(
              data: (comparisons) {
                final change = comparisons.thisMonthVsLastMonth;
                final isUp = change.isUp;
                final sign = isUp ? '+' : '';
                return _ComparisonTile(
                  label: l10n.vsLastMonth,
                  value: '$sign${change.percentChange.toStringAsFixed(1)}%',
                  isUp: isUp,
                );
              },
              orElse: () => _MetricTile(
                label: l10n.vsLastMonth,
                value: '...',
                icon: Icons.trending_flat_rounded,
                iconColor: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // 3. REVENUE BREAKDOWN DONUT CHART (if revenue > 0)
        if (report.revenue > 0) ...[
          _MonthlyBreakdownCard(report: report),
          const SizedBox(height: 14),
        ],

        // 4. TOP 5 PRODUCTS WITH PROGRESS BARS
        _TopProductsCard(report: report),

        const SizedBox(height: 14),

        // 5. EXPENSE BREAKDOWN BY CATEGORY
        _ExpenseBreakdownCard(report: report),

        const SizedBox(height: 14),

        // 6. LOCALIZED SUMMARY SENTENCE INFO CARD
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colors.outline.withValues(alpha: 0.15),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(
                icon: Icons.info_outline_rounded,
                size: 32,
                iconSize: 18,
                radius: 10,
                color: colors.primary,
                backgroundColor: colors.primary.withValues(alpha: 0.12),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  report.explanationFor(context.appLanguage),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.onSurface,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    if (month >= 1 && month <= 12) return months[month - 1];
    return 'Month $month';
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bg = isDark
        ? AppColors.darkSurfaceContainerHigh
        : AppColors.lightSurfaceContainer;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.sky.withValues(alpha: isDark ? 0.20 : 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconBadge(
                icon: icon,
                color: iconColor,
                backgroundColor: iconColor.withValues(alpha: 0.14),
                size: 30,
                iconSize: 16,
                radius: 8,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonTile extends StatelessWidget {
  final String label;
  final String value;
  final bool isUp;

  const _ComparisonTile({
    required this.label,
    required this.value,
    required this.isUp,
  });

  @override
  Widget build(BuildContext context) {
    final semantics = context.semanticColors;
    final color = isUp ? semantics.success : semantics.error;
    final icon = isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyBreakdownCard extends StatelessWidget {
  final MonthlyReportResult report;

  const _MonthlyBreakdownCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    final revenue = report.revenue;
    final cogs = report.cogs.clamp(0.0, revenue);
    final expenses = report.expensesTotal.clamp(0.0, revenue - cogs);
    final profit = (revenue - cogs - expenses).clamp(0.0, revenue);

    final cogsPct = (cogs / revenue) * 100.0;
    final expPct = (expenses / revenue) * 100.0;
    final profitPct = (profit / revenue) * 100.0;

    const cogsColor = Color(0xFF818CF8);
    final expColor = semantics.warning;
    final profitColor = semantics.success;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: Icons.pie_chart_rounded,
                color: colors.primary,
                backgroundColor: colors.primary.withValues(alpha: 0.12),
                size: 36,
                iconSize: 20,
                radius: 10,
              ),
              const SizedBox(width: 10),
              Text(
                l10n.breakdownTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 140,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 3,
                    centerSpaceRadius: 42,
                    sections: [
                      PieChartSectionData(
                        color: profitColor,
                        value: profit > 0 ? profit : 0.01,
                        title: '',
                        radius: 18,
                      ),
                      PieChartSectionData(
                        color: cogsColor,
                        value: cogs > 0 ? cogs : 0.01,
                        title: '',
                        radius: 18,
                      ),
                      PieChartSectionData(
                        color: expColor,
                        value: expenses > 0 ? expenses : 0.01,
                        title: '',
                        radius: 18,
                      ),
                    ],
                  ),
                ),
                Text(
                  CurrencyFormatter.format(revenue),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _LegendItem(
            color: profitColor,
            label: l10n.profitWord,
            percentage: profitPct,
            amount: profit,
          ),
          const SizedBox(height: 6),
          _LegendItem(
            color: cogsColor,
            label: l10n.cogs,
            percentage: cogsPct,
            amount: cogs,
          ),
          const SizedBox(height: 6),
          _LegendItem(
            color: expColor,
            label: l10n.expenses,
            percentage: expPct,
            amount: expenses,
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final double percentage;
  final double amount;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.percentage,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          '${percentage.toStringAsFixed(1)}%',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          CurrencyFormatter.format(amount),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _TopProductsCard extends StatelessWidget {
  final MonthlyReportResult report;

  const _TopProductsCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    final topProducts = report.topProducts;
    final maxRevenue = topProducts.isEmpty
        ? 1.0
        : topProducts.fold<double>(0.0, (m, it) => it.revenue > m ? it.revenue : m);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: Icons.emoji_events_rounded,
                color: semantics.warning,
                backgroundColor: semantics.warning.withValues(alpha: 0.14),
                size: 36,
                iconSize: 20,
                radius: 10,
              ),
              const SizedBox(width: 10),
              Text(
                l10n.top5Products,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (topProducts.isEmpty)
            Text(
              l10n.noSalesThisMonth,
              style: TextStyle(
                fontSize: 12.5,
                color: colors.onSurfaceVariant,
              ),
            )
          else
            ...topProducts.asMap().entries.map((entry) {
              final rank = entry.key + 1;
              final item = entry.value;
              final ratio = maxRevenue > 0
                  ? (item.revenue / maxRevenue).clamp(0.05, 1.0)
                  : 0.05;

              final isTop3 = rank <= 3;
              final badgeBg = isTop3
                  ? colors.primary.withValues(alpha: 0.12)
                  : colors.surfaceContainerHighest;
              final badgeFg = isTop3 ? colors.primary : colors.onSurfaceVariant;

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
                            color: badgeBg,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$rank',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: badgeFg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.product.name,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          CurrencyFormatter.format(item.revenue),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      child: Container(
                        height: 5,
                        color: colors.surfaceContainerHighest,
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: ratio,
                          child: Container(
                            decoration: BoxDecoration(
                              color: rank == 1 ? colors.primary : const Color(0xFF5B86B6),
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _ExpenseBreakdownCard extends StatelessWidget {
  final MonthlyReportResult report;

  const _ExpenseBreakdownCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    final breakdown = report.expenseBreakdown;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: Icons.receipt_long_rounded,
                color: colors.primary,
                backgroundColor: colors.primary.withValues(alpha: 0.12),
                size: 36,
                iconSize: 20,
                radius: 10,
              ),
              const SizedBox(width: 10),
              Text(
                l10n.expenseBreakdown,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (breakdown.isEmpty)
            Text(
              l10n.noExpensesThisMonth,
              style: TextStyle(
                fontSize: 12.5,
                color: colors.onSurfaceVariant,
              ),
            )
          else
            ...breakdown.map((cat) {
              final catColor = _categoryColor(context, cat.category);
              final ratio = (cat.percentOfTotal / 100.0).clamp(0.04, 1.0);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconBadge(
                          icon: _categoryIcon(cat.category),
                          color: catColor,
                          backgroundColor: catColor.withValues(alpha: 0.14),
                          size: 26,
                          iconSize: 14,
                          radius: 8,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.formatCategory(cat.category),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${cat.percentOfTotal.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: catColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          CurrencyFormatter.format(cat.amount),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      child: Container(
                        height: 5,
                        color: colors.surfaceContainerHighest,
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: ratio,
                          child: Container(
                            decoration: BoxDecoration(
                              color: catColor,
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Color _categoryColor(BuildContext context, String category) {
    switch (category.toLowerCase()) {
      case 'rent':
        return const Color(0xFF38BDF8); // Sky
      case 'electricity':
        return const Color(0xFFF59E0B); // Amber
      case 'transport':
        return const Color(0xFF818CF8); // Indigo
      case 'wages':
        return const Color(0xFF10B981); // Emerald
      default:
        return const Color(0xFF8B5CF6); // Purple
    }
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'rent':
        return Icons.storefront_rounded;
      case 'electricity':
        return Icons.bolt_rounded;
      case 'transport':
        return Icons.local_shipping_rounded;
      case 'wages':
        return Icons.badge_rounded;
      default:
        return Icons.receipt_rounded;
    }
  }
}
