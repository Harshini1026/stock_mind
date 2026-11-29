import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_date_formatter.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/assistant/l10n/assistant_strings.dart';
import '../../../domain/models/analytics_models.dart';
import '../reports_providers.dart';

class DailyReportCard extends ConsumerWidget {
  final DailyReportResult report;

  const DailyReportCard({super.key, required this.report});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final voiceState = ref.watch(reportsVoiceNotifierProvider);
    final isSpeaking =
        voiceState.isSpeaking &&
        voiceState.activeReportId == 'daily_${report.date.toIso8601String()}';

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
                      context.l10n.dailyReport,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppDateFormatter.formatDate(
                        report.date,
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
                        AssistantStrings.dailyReportExplanation(
                          report.revenue.toInt(),
                          report.estimatedProfit.toInt(),
                          report.billsCount,
                          report.lowStockAlerts.length,
                        );

                    ref
                        .read(reportsVoiceNotifierProvider.notifier)
                        .speakReport(
                          'daily_${report.date.toIso8601String()}',
                          localizedSpeech,
                        );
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

            // Estimated Profit (Large, prominent)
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

            // Financial Metrics Grid: Revenue, COGS, Expense Share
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
                    value: CurrencyFormatter.format(report.expenseShare),
                    icon: Icons.receipt_outlined,
                    iconColor: semantics.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Operational stats: Bills count, Products sold, Low-stock alerts
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statItem(
                    context: context,
                    label: context.l10n.billsCount(report.billsCount),
                    value: '${report.billsCount}',
                    icon: Icons.receipt_long_outlined,
                  ),
                  Container(
                    height: 28,
                    width: 1,
                    color: colors.outline.withValues(alpha: 0.2),
                  ),
                  _statItem(
                    context: context,
                    label: context.l10n.productsSold(
                      report.productsSold.length,
                    ),
                    value: '${report.productsSold.length}',
                    icon: Icons.shopping_bag_outlined,
                  ),
                  Container(
                    height: 28,
                    width: 1,
                    color: colors.outline.withValues(alpha: 0.2),
                  ),
                  _statItem(
                    context: context,
                    label: context.l10n.statLowStockAlerts,
                    value: '${report.lowStockAlerts.length}',
                    icon: Icons.warning_amber_rounded,
                    valueColor: report.lowStockAlerts.isNotEmpty
                        ? semantics.error
                        : colors.onSurface,
                  ),
                ],
              ),
            ),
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

  Widget _statItem({
    required BuildContext context,
    required String label,
    required String value,
    required IconData icon,
    Color? valueColor,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: colors.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: valueColor ?? colors.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: colors.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
