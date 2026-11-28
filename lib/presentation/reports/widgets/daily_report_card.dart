import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/analytics_models.dart';
import '../reports_providers.dart';

class DailyReportCard extends ConsumerWidget {
  final DailyReportResult report;

  const DailyReportCard({super.key, required this.report});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voiceState = ref.watch(reportsVoiceNotifierProvider);
    final isSpeaking = voiceState.isSpeaking &&
        voiceState.activeReportId == 'daily_${report.date.toIso8601String()}';

    final isProfitPositive = report.estimatedProfit >= 0;
    final profitColor = isProfitPositive ? AppColors.successGreen : AppColors.alertRed;
    final dateFormatter = DateFormat('EEE, dd MMM yyyy');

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
                    const Text('Daily Performance',
                        style: AppTextStyles.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      dateFormatter.format(report.date),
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
                          'daily_${report.date.toIso8601String()}',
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

            // Estimated Profit (Large, prominent)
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
                    'Estimated Net Profit',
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

            // Financial Metrics Grid: Revenue, COGS, Expense Share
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
                    label: 'Product Cost',
                    value: CurrencyFormatter.format(report.cogs),
                    icon: Icons.inventory_2_outlined,
                    iconColor: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricBox(
                    label: 'Expense Share',
                    value: CurrencyFormatter.format(report.expenseShare),
                    icon: Icons.receipt_outlined,
                    iconColor: AppColors.warningOrange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Operational stats: Bills count, Products sold, Low-stock alerts
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceCardAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statItem(
                    label: 'Bills Count',
                    value: '${report.billsCount}',
                    icon: Icons.receipt_long_outlined,
                  ),
                  Container(height: 28, width: 1, color: AppColors.border),
                  _statItem(
                    label: 'Products Sold',
                    value: '${report.productsSold.length}',
                    icon: Icons.shopping_bag_outlined,
                  ),
                  Container(height: 28, width: 1, color: AppColors.border),
                  _statItem(
                    label: 'Low Stock Alerts',
                    value: '${report.lowStockAlerts.length}',
                    icon: Icons.warning_amber_rounded,
                    valueColor: report.lowStockAlerts.isNotEmpty
                        ? AppColors.alertRed
                        : AppColors.textPrimary,
                  ),
                ],
              ),
            ),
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

  Widget _statItem({
    required String label,
    required String value,
    required IconData icon,
    Color? valueColor,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
