import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/analytics_models.dart';
import '../reports_providers.dart';

class MonthlyReportCard extends ConsumerWidget {
  final MonthlyReportResult report;

  const MonthlyReportCard({super.key, required this.report});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voiceState = ref.watch(reportsVoiceNotifierProvider);
    final reportKey = 'monthly_${report.year}_${report.month}';
    final isSpeaking = voiceState.isSpeaking && voiceState.activeReportId == reportKey;

    final isProfitPositive = report.estimatedProfit >= 0;
    final profitColor = isProfitPositive ? AppColors.successGreen : AppColors.alertRed;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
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
                    const Text('Monthly P&L', style: AppTextStyles.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      '${_monthName(report.month)} ${report.year}',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.textSecondary),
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
                    ref.read(reportsVoiceNotifierProvider.notifier).speakReport(
                          reportKey,
                          report.explanation,
                        );
                  },
                  icon: Icon(
                    isSpeaking
                        ? Icons.volume_up_rounded
                        : Icons.volume_up_outlined,
                    size: 18,
                    color: isSpeaking
                        ? AppColors.primaryGreen
                        : AppColors.textSecondary,
                  ),
                  label: Text(
                    isSpeaking ? 'Speaking...' : 'Read aloud',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isSpeaking
                          ? AppColors.primaryGreen
                          : AppColors.textSecondary,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: isSpeaking
                        ? AppColors.surfaceGreenContainer
                        : AppColors.surfaceCardAlt,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                    ? AppColors.surfaceGreenContainer.withValues(alpha: 0.5)
                    : AppColors.alertRedLight.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isProfitPositive
                      ? AppColors.primaryGreen.withValues(alpha: 0.3)
                      : AppColors.alertRed.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Net Profit',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isProfitPositive
                          ? AppColors.primaryDark
                          : AppColors.alertRed,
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
                        isProfitPositive ? '(Laabam)' : '(Nashtam)',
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
                    label: 'Revenue',
                    value: CurrencyFormatter.format(report.revenue),
                    icon: Icons.payments_outlined,
                    iconColor: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricBox(
                    label: 'COGS',
                    value: CurrencyFormatter.format(report.cogs),
                    icon: Icons.inventory_2_outlined,
                    iconColor: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricBox(
                    label: 'Operating Exp',
                    value: CurrencyFormatter.format(report.expensesTotal),
                    icon: Icons.receipt_outlined,
                    iconColor: AppColors.warningOrange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Top 5 Products Section
            Row(
              children: [
                const Icon(Icons.star_rounded,
                    size: 18, color: AppColors.warningOrange),
                const SizedBox(width: 6),
                const Text('Top 5 Products', style: AppTextStyles.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            if (report.topProducts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text('No sales recorded for this month',
                    style: AppTextStyles.bodySmall),
              )
            else
              ...report.topProducts.asMap().entries.map((entry) {
                final index = entry.key + 1;
                final item = entry.value;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCardAlt,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: index <= 3
                              ? AppColors.primaryGreen
                              : AppColors.textSecondary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$index',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.product.name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${item.unitsSold.toStringAsFixed(item.unitsSold == item.unitsSold.roundToDouble() ? 0 : 1)} ${item.product.unit}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        CurrencyFormatter.format(item.revenue),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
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
                const Icon(Icons.pie_chart_outline_rounded,
                    size: 18, color: AppColors.primaryDark),
                const SizedBox(width: 6),
                const Text('Expense Breakdown', style: AppTextStyles.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            if (report.expenseBreakdown.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text('No expenses recorded for this month',
                    style: AppTextStyles.bodySmall),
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
                          color: _categoryColor(cat.category),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          cat.category,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        '${cat.percentOfTotal.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        CurrencyFormatter.format(cat.amount),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 16),

            // Tanglish summary line
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceGreenContainer.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 16, color: AppColors.primaryDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      report.explanation,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primaryDark,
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
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceCardAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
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
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'rent':
        return Colors.indigo;
      case 'electricity':
        return Colors.amber.shade800;
      case 'transport':
        return Colors.teal;
      case 'wages':
        return Colors.deepPurple;
      default:
        return Colors.blueGrey;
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
      'December'
    ];
    if (month >= 1 && month <= 12) return months[month - 1];
    return 'Month $month';
  }
}
