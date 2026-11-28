import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/analytics_models.dart';
import '../../../domain/services/domain_providers.dart';
import 'voice_explain_button.dart';

class SalesTrendCard extends ConsumerWidget {
  const SalesTrendCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trendAsync = ref.watch(sevenDaySalesTrendProvider);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      color: Colors.white,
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
                    color: AppColors.surfaceGreenContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.show_chart_rounded,
                    color: AppColors.primaryGreen,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '7-Day Sales Trend',
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        'Daily collection & today\'s pulse',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                trendAsync.maybeWhen(
                  data: (trend) => VoiceExplainButton(
                    cardId: 'card_sales_trend',
                    textToSpeak: trend.explanation,
                    tooltip: 'Explain 7-day trend',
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
                child: Text('Error: $err', style: const TextStyle(color: AppColors.alertRed)),
              ),
              data: (trend) {
                if (trend.points.isEmpty) {
                  return const SizedBox(
                    height: 120,
                    child: Center(child: Text('No sales recorded this week.')),
                  );
                }

                return Column(
                  children: [
                    // Summary pills
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total: ${formatRupees(trend.totalSales)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Avg: ${formatRupees(trend.averageDailySales)}/day',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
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
            getTooltipColor: (_) => isDark ? AppColors.darkSurfaceContainerHigh : AppColors.navy,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = spot.x.toInt();
                final pt = points[idx];
                final isTodayLabel = pt.isToday ? ' (Today)' : '';
                return LineTooltipItem(
                  '${pt.dayLabel}$isTodayLabel\n${formatRupees(spot.y)}',
                  const TextStyle(
                    color: Colors.white,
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
                    pt.dayLabel,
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
