import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_date_formatter.dart';
import '../../../../core/l10n/app_display_formatters.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/assistant/l10n/assistant_strings.dart';
import '../../../domain/models/analytics_models.dart';
import '../reports_providers.dart';

class MonthlyReportCard extends ConsumerWidget {
  final MonthlyReportResult report;

  const MonthlyReportCard({super.key, required this.report});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final voiceState = ref.watch(reportsVoiceNotifierProvider);
    final reportKey = 'monthly_${report.year}_${report.month}';
    final isSpeaking =
        voiceState.isSpeaking && voiceState.activeReportId == reportKey;

    final isProfitPositive = report.estimatedProfit >= 0;
    final profitColor = isProfitPositive ? semantics.success : semantics.error;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title & Read aloud button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.monthlyReport,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppDateFormatter.formatMonthYear(
                        DateTime(report.year, report.month, 1),
                        language: context.l10n.language,
                      ),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () {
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
                  icon: Icon(
                    isSpeaking
                        ? Icons.volume_up_rounded
                        : Icons.volume_up_outlined,
                    size: 18,
                    color: isSpeaking
                        ? colors.onPrimaryContainer
                        : colors.onSurfaceVariant,
                  ),
                  label: Text(
                    isSpeaking
                        ? context.l10n.stopReadAloud
                        : context.l10n.readAloud,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isSpeaking
                          ? colors.onPrimaryContainer
                          : colors.onSurfaceVariant,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: isSpeaking
                        ? colors.primaryContainer
                        : colors.surfaceContainer,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Net Profit Banner (Large)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isProfitPositive
                    ? semantics.successContainer.withValues(alpha: 0.5)
                    : semantics.errorContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isProfitPositive
                      ? semantics.success.withValues(alpha: 0.3)
                      : semantics.error.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.statEstimatedProfit,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isProfitPositive
                          ? semantics.onSuccessContainer
                          : semantics.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        CurrencyFormatter.format(report.estimatedProfit),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: profitColor,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isProfitPositive
                            ? context.l10n.profitTag
                            : context.l10n.lossTag,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: profitColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Financial Metrics Grid: Revenue, COGS, Operating Expenses
            Row(
              children: [
                Expanded(
                  child: _metricBox(
                    context: context,
                    label: context.l10n.revenue,
                    value: CurrencyFormatter.format(report.revenue),
                    icon: Icons.payments_outlined,
                    iconColor: colors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricBox(
                    context: context,
                    label: context.l10n.cogs,
                    value: CurrencyFormatter.format(report.cogs),
                    icon: Icons.inventory_2_outlined,
                    iconColor: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricBox(
                    context: context,
                    label: context.l10n.expenses,
                    value: CurrencyFormatter.format(report.expensesTotal),
                    icon: Icons.receipt_outlined,
                    iconColor: semantics.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Top 5 Products Section
            Row(
              children: [
                Icon(Icons.star_rounded, size: 18, color: semantics.warning),
                const SizedBox(width: 6),
                Text(
                  context.l10n.top5Products,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (report.topProducts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  context.l10n.noSalesThisMonth,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              )
            else
              ...report.topProducts.asMap().entries.map((entry) {
                final index = entry.key + 1;
                final item = entry.value;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 10,
                  ),
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: index <= 3
                              ? colors.primary
                              : colors.surfaceContainerHigh,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$index',
                          style: TextStyle(
                            color: index <= 3
                                ? colors.onPrimary
                                : colors.onSurfaceVariant,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.product.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${item.unitsSold.toStringAsFixed(item.unitsSold == item.unitsSold.roundToDouble() ? 0 : 1)} ${context.formatUnit(item.product.unit)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        CurrencyFormatter.format(item.revenue),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 20),

            // Expense Breakdown by Category (Plain rows, no charts)
            Row(
              children: [
                Icon(
                  Icons.pie_chart_outline_rounded,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  context.l10n.expenseBreakdown,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (report.expenseBreakdown.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  context.l10n.noExpensesThisMonth,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              )
            else
              ...report.expenseBreakdown.map((cat) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5.0),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _categoryColor(context, cat.category),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.formatCategory(cat.category),
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        '${cat.percentOfTotal.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        CurrencyFormatter.format(cat.amount),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 16),

            // Localized summary line
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      report.explanationFor(context.appLanguage),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricBox({
    required BuildContext context,
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Color _categoryColor(BuildContext context, String category) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    switch (category.toLowerCase()) {
      case 'rent':
        return colors.primary;
      case 'electricity':
        return semantics.warning;
      case 'transport':
        return colors.secondary;
      case 'wages':
        return colors.tertiary;
      default:
        return colors.outline;
    }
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
