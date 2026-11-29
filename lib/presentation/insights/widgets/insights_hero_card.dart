import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../domain/services/domain_providers.dart';
import '../../common/common.dart';

/// Hero Card for Business Insights:
/// - Navy gradient background (HeroGradient)
/// - Total sales for selected period (7 vs 30 days)
/// - Trend chip (StatTrendChip)
/// - 3 mini stats divided by thin vertical lines: Best seller, Average / day, Growth
class InsightsHeroCard extends ConsumerWidget {
  const InsightsHeroCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selectedDays = ref.watch(insightsBestSellerDaysProvider);
    final metricsAsync = ref.watch(insightsPeriodMetricsProvider);

    return Container(
      decoration: BoxDecoration(
        gradient: HeroGradient.of(context),
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: metricsAsync.when(
        data: (metrics) => _buildContent(context, l10n, selectedDays, metrics),
        loading: () => const SizedBox(
          height: 140,
          child: Center(
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2.5,
            ),
          ),
        ),
        error: (err, _) => SizedBox(
          height: 140,
          child: Center(
            child: Text(
              err.toString(),
              style: const TextStyle(color: Colors.white70, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    UiStringsResolver l10n,
    int selectedDays,
    InsightsPeriodMetrics metrics,
  ) {
    final currencyFormat = '₹${metrics.totalSales.toStringAsFixed(0)}';
    final avgFormat = '₹${metrics.averageDailySales.toStringAsFixed(0)}';
    final isPositive = metrics.growthPercentage >= 0;
    final growthSign = isPositive ? '+' : '';
    final growthText = '$growthSign${metrics.growthPercentage.toStringAsFixed(1)}%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header row: Period label & Trend Chip
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                l10n.totalSalesPeriod(selectedDays),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            StatTrendChip(
              label: growthText,
              isPositive: isPositive,
            ),
          ],
        ),

        const SizedBox(height: 8),

        // Big sales amount
        Text(
          currencyFormat,
          style: AppTextStyles.displayLarge.copyWith(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),

        const SizedBox(height: 16),

        // Thin separator
        Container(
          height: 1,
          color: Colors.white.withValues(alpha: 0.15),
        ),

        const SizedBox(height: 12),

        // 3 mini stats row
        Row(
          children: [
            // Best seller
            Expanded(
              child: _buildMiniStat(
                label: l10n.bestSellerLabel,
                value: metrics.topSellerName,
              ),
            ),
            _buildVerticalDivider(),
            // Average per day
            Expanded(
              child: _buildMiniStat(
                label: l10n.avgPerDayLabel,
                value: avgFormat,
              ),
            ),
            _buildVerticalDivider(),
            // Growth
            Expanded(
              child: _buildMiniStat(
                label: l10n.growthLabel,
                value: growthText,
                valueColor: isPositive
                    ? const Color(0xFF6EE7B7) // Soft mint green
                    : const Color(0xFFFCA5A5), // Soft red
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      height: 28,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: Colors.white.withValues(alpha: 0.15),
    );
  }

  Widget _buildMiniStat({
    required String label,
    required String value,
    Color valueColor = Colors.white,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 11,
            fontWeight: FontWeight.w400,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
