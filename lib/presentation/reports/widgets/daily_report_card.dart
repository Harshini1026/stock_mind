import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_date_formatter.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/assistant/l10n/assistant_strings.dart';
import '../../../domain/models/analytics_models.dart';
import '../../common/common.dart';
import '../reports_providers.dart';

/// Redesigned Daily Report View (Section 4):
/// - Hero Profit Card (navy gradient) with "Estimated profit", amount in large bold text,
///   localized Profit / Loss word, green/red accent chip, and circular read aloud button
/// - 2x2 grid of tinted tiles: Revenue, Product cost, Expenses, Bills (fitted numbers)
/// - Breakdown card: donut chart (fl_chart PieChart) showing revenue split into product cost, expenses & profit
/// - Alerts row: Low stock count & Expiring count as two tinted chips
/// - Localized summary sentence in light info card
class DailyReportCard extends ConsumerWidget {
  final DailyReportResult report;

  const DailyReportCard({super.key, required this.report});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;
    final voiceState = ref.watch(reportsVoiceNotifierProvider);
    final isSpeaking =
        voiceState.isSpeaking &&
        voiceState.activeReportId == 'daily_${report.date.toIso8601String()}';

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
                        AppDateFormatter.formatDate(
                          report.date,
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

        // 2. 2x2 GRID OF TINTED TILES: Revenue, Product cost, Expenses, Bills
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
              iconColor: const Color(0xFF38BDF8), // Sky
            ),
            _MetricTile(
              label: l10n.cogs,
              value: CurrencyFormatter.format(report.cogs),
              icon: Icons.inventory_2_rounded,
              iconColor: const Color(0xFF818CF8), // Indigo
            ),
            _MetricTile(
              label: l10n.expenses,
              value: CurrencyFormatter.format(report.expenseShare),
              icon: Icons.receipt_long_rounded,
              iconColor: semantics.warning,
            ),
            _MetricTile(
              label: l10n.billsCount(report.billsCount),
              value: '${report.billsCount}',
              icon: Icons.confirmation_number_rounded,
              iconColor: const Color(0xFF10B981), // Emerald
            ),
          ],
        ),

        const SizedBox(height: 14),

        // 3. REVENUE BREAKDOWN DONUT CHART (if revenue > 0)
        if (report.revenue > 0) ...[
          _DailyBreakdownCard(report: report),
          const SizedBox(height: 14),
        ],

        // 4. ALERTS ROW: Low stock & Expiring chips
        Row(
          children: [
            Expanded(
              child: _AlertChipTile(
                icon: Icons.warning_amber_rounded,
                label: l10n.statLowStockAlerts,
                count: report.lowStockAlerts.length,
                isWarning: report.lowStockAlerts.isNotEmpty,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AlertChipTile(
                icon: Icons.event_busy_rounded,
                label: l10n.statusExpired,
                count: report.expiringAlerts.length,
                isWarning: report.expiringAlerts.isNotEmpty,
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // 5. LOCALIZED SUMMARY SENTENCE INFO CARD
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
}

/// Tinted tile with IconBadge and FittedBox value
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

/// Alert chip tile
class _AlertChipTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final bool isWarning;

  const _AlertChipTile({
    required this.icon,
    required this.label,
    required this.count,
    required this.isWarning,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final color = isWarning ? semantics.error : semantics.success;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Revenue Breakdown Donut Card
class _DailyBreakdownCard extends StatelessWidget {
  final DailyReportResult report;

  const _DailyBreakdownCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    final revenue = report.revenue;
    final cogs = report.cogs.clamp(0.0, revenue);
    final expenses = report.expenseShare.clamp(0.0, revenue - cogs);
    final profit = (revenue - cogs - expenses).clamp(0.0, revenue);

    final cogsPct = (cogs / revenue) * 100.0;
    final expPct = (expenses / revenue) * 100.0;
    final profitPct = (profit / revenue) * 100.0;

    const cogsColor = Color(0xFF818CF8); // Indigo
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
          // Donut chart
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
          // Legend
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
