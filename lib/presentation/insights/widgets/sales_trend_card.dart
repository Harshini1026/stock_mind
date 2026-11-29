import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_date_formatter.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/analytics_models.dart';
import '../../../domain/services/domain_providers.dart';
import 'voice_explain_button.dart';

class SalesTrendCard extends ConsumerWidget {
  const SalesTrendCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trendAsync = ref.watch(sevenDaySalesTrendProvider);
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
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.show_chart_rounded,
                    color: colors.onPrimaryContainer,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.salesTrend7Days,
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        context.l10n.dailyCollectionPulse,
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                trendAsync.maybeWhen(
                  data: (trend) => VoiceExplainButton(
                    cardId: 'card_sales_trend',
                    textToSpeak: trend.explanationFor(context.appLanguage),
                    tooltip: context.l10n.readAloud,
                  ),
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            trendAsync.when(
              loading: () => const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text('Error: $err', style: TextStyle(color: semantics.error)),
              ),
              data: (trend) {
                if (trend.points.isEmpty) {
                  return SizedBox(
                    height: 120,
                    child: Center(child: Text(context.l10n.noSalesThisWeek)),
                  );
                }

                return Column(
                  children: [
                    // Summary pills
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${context.l10n.total}: ${formatRupees(trend.totalSales)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          '${context.l10n.avgPerDay}: ${formatRupees(trend.averageDailySales)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Line Chart
                    SizedBox(
                      height: 170,
                      child: _buildChart(context, trend),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart(BuildContext context, SevenDaySalesTrend trend) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final points = trend.points;
    final spots = <FlSpot>[];
    double maxY = 0.0;

    for (int i = 0; i < points.length; i++) {
      final amt = points[i].totalSales;
      spots.add(FlSpot(i.toDouble(), amt));
      if (amt > maxY) maxY = amt;
    }

    if (maxY == 0.0) maxY = 1000.0;
    // Add 15% ceiling for nice chart headroom
    maxY = maxY * 1.15;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (points.length - 1).toDouble(),
        minY: 0,
        maxY: maxY,
        lineTouchData: LineTouchData(
          handleBuiltInTouches: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => isDark ? colors.surfaceContainerHighest : colors.inverseSurface,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = spot.x.toInt();
                final pt = points[idx];
                final dayName = AppDateFormatter.weekdayNameShort(
                  pt.date.weekday,
                  context.appLanguage,
                );
                final isTodayLabel = pt.isToday ? ' (${context.l10n.today})' : '';
                return LineTooltipItem(
                  '$dayName$isTodayLabel\n${formatRupees(spot.y)}',
                  TextStyle(
                    color: colors.onInverseSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              }).toList();
            },
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: math.max(100.0, maxY / 4),
          getDrawingHorizontalLine: (value) => FlLine(
            color: colors.outline.withValues(alpha: 0.25),
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: 1,
              getTitlesWidget: (val, meta) {
                final idx = val.toInt();
                if (idx < 0 || idx >= points.length) {
                  return const SizedBox.shrink();
                }
                final pt = points[idx];
                final isToday = pt.isToday;
                return Padding(
                  padding: const EdgeInsets.only(top: 6.0),
                  child: Text(
                    AppDateFormatter.weekdayNameShort(
                      pt.date.weekday,
                      context.appLanguage,
                    ),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                      color: isToday
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.35,
            color: colors.primary,
            barWidth: 3.5,
            isStrokeCapRound: true,
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  colors.primary.withValues(alpha: 0.35),
                  colors.primary.withValues(alpha: 0.02),
                ],
              ),
            ),
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                final isToday = index == points.length - 1;
                if (isToday) {
                  // Today point is highlighted prominently
                  return FlDotCirclePainter(
                    radius: 6,
                    color: colors.primary,
                    strokeWidth: 3,
                    strokeColor: colors.surface,
                  );
                }
                return FlDotCirclePainter(
                  radius: 3.5,
                  color: colors.surface,
                  strokeWidth: 2,
                  strokeColor: colors.primary,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
