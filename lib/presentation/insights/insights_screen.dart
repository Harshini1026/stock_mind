import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../domain/models/models.dart';
import '../../domain/services/domain_providers.dart';

/// Temporary verification screen for Phase 3 domain services.
/// Displays live forecast, reorder suggestions, slow movers with discount safety,
/// growth products, and monthly financial summaries as scrollable cards.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestionsAsync = ref.watch(businessSuggestionsProvider);
    final reorderAsync = ref.watch(reorderSuggestionsProvider);
    final slowMoversAsync = ref.watch(slowMoverDiscountsProvider);
    final growthAsync = ref.watch(topGrowthProductsProvider);
    final monthlyAsync = ref.watch(monthlyReportProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Business Insights'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // 1. Business Partner Suggestions Section
          _buildSectionHeader(
            icon: Icons.lightbulb_outline_rounded,
            title: 'Partner Suggestions',
            subtitle: 'Actionable advice from business logic',
          ),
          suggestionsAsync.when(
            loading: () => const _LoadingCard(),
            error: (err, _) => _ErrorCard(error: err.toString()),
            data: (suggestions) {
              if (suggestions.isEmpty) {
                return const _EmptyCard(message: 'No immediate business suggestions.');
              }
              return Column(
                children: suggestions.map((s) => _buildSuggestionCard(s)).toList(),
              );
            },
          ),

          const SizedBox(height: 24),

          // 2. Reorder & Restock Recommendations
          _buildSectionHeader(
            icon: Icons.inventory_rounded,
            title: 'Reorder Suggestions',
            subtitle: 'Rule: stock - (avgDaily x deliveryDays) <= safetyStock',
          ),
          reorderAsync.when(
            loading: () => const _LoadingCard(),
            error: (err, _) => _ErrorCard(error: err.toString()),
            data: (batch) {
              if (batch.items.isEmpty) {
                return const _EmptyCard(message: 'All inventory healthy. No reorders needed.');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLightGreen,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      batch.explanation,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ...batch.items.map((item) => _buildReorderCard(item)),
                ],
              );
            },
          ),

          const SizedBox(height: 24),

          // 3. Slow Movers & 5% Discount Analysis
          _buildSectionHeader(
            icon: Icons.discount_outlined,
            title: 'Slow Movers & Discount Safety',
            subtitle: 'Weekly sales < 10% stock & stock > safety stock',
          ),
          slowMoversAsync.when(
            loading: () => const _LoadingCard(),
            error: (err, _) => _ErrorCard(error: err.toString()),
            data: (summary) {
              if (summary.items.isEmpty) {
                return const _EmptyCard(message: 'No slow moving products found.');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLightGreen,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      summary.explanation,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ...summary.items.map((item) => _buildDiscountCard(item)),
                ],
              );
            },
          ),

          const SizedBox(height: 24),

          // 4. Top Growth Products (Demand Surging)
          _buildSectionHeader(
            icon: Icons.trending_up_rounded,
            title: 'Rising Demand Products',
            subtitle: 'Endha product future-la adhigama sell aagum',
          ),
          growthAsync.when(
            loading: () => const _LoadingCard(),
            error: (err, _) => _ErrorCard(error: err.toString()),
            data: (growthList) {
              if (growthList.isEmpty) {
                return const _EmptyCard(message: 'No growing products detected.');
              }
              return Column(
                children: growthList.map((g) => _buildGrowthCard(g)).toList(),
              );
            },
          ),

          const SizedBox(height: 24),

          // 5. Monthly Financial Summary
          _buildSectionHeader(
            icon: Icons.bar_chart_rounded,
            title: 'Monthly Summary',
            subtitle: 'Revenue, COGS, Expenses & Profit',
          ),
          monthlyAsync.when(
            loading: () => const _LoadingCard(),
            error: (err, _) => _ErrorCard(error: err.toString()),
            data: (report) => _buildMonthlyReportCard(report),
          ),

          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surfaceGreenContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleLarge),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTextStyles.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionCard(BusinessSuggestion suggestion) {
    final Color badgeColor;
    final String priorityLabel;
    switch (suggestion.priority) {
      case SuggestionPriority.high:
        badgeColor = AppColors.alertRed;
        priorityLabel = 'HIGH PRIORITY';
        break;
      case SuggestionPriority.medium:
        badgeColor = AppColors.primaryDark;
        priorityLabel = 'RECOMMENDED';
        break;
      case SuggestionPriority.low:
        badgeColor = AppColors.textMuted;
        priorityLabel = 'REVIEW';
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withAlpha(25),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: badgeColor.withAlpha(80)),
                  ),
                  child: Text(
                    priorityLabel,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: badgeColor),
                  ),
                ),
                Text(
                  suggestion.type.name.toUpperCase(),
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(suggestion.title, style: AppTextStyles.titleMedium),
            const SizedBox(height: 6),
            Text(
              suggestion.explanation,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReorderCard(ReorderAnalysis item) {
    final isUrgent = item.urgency == UrgencyLevel.urgent;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    item.product.name,
                    style: AppTextStyles.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isUrgent ? AppColors.alertRedLight : AppColors.surfaceGreenContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isUrgent ? 'URGENT TODAY' : 'ORDER SOON',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isUrgent ? AppColors.alertRed : AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.explanation,
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order: ${item.suggestedQuantity} ${item.product.unit}',
                  style: AppTextStyles.titleMedium.copyWith(color: AppColors.primaryDark),
                ),
                Text(
                  'Est. Cost: ${CurrencyFormatter.format(item.estimatedLineCost)}',
                  style: AppTextStyles.titleMedium,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscountCard(SlowMoverDiscount item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(item.product.name, style: AppTextStyles.titleMedium),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: item.isSafe ? AppColors.surfaceGreenContainer : AppColors.alertRedLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.isSafe ? 'SAFE DISCOUNT' : 'NOT SAFE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: item.isSafe ? AppColors.primaryDark : AppColors.alertRed,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(item.explanation, style: AppTextStyles.bodyMedium),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Locked: ${CurrencyFormatter.format(item.stockValueLocked)}',
                  style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Disc: ${CurrencyFormatter.format(item.discountedPrice)} (P/U: ${CurrencyFormatter.format(item.profitPerUnitAfter)})',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: item.isSafe ? AppColors.primaryDark : AppColors.alertRed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrowthCard(GrowthProduct g) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(g.product.name, style: AppTextStyles.titleMedium),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceGreenContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '+${g.trendPercent.toStringAsFixed(1)}% TREND',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(g.explanation, style: AppTextStyles.bodyMedium),
            const SizedBox(height: 8),
            Text(
              'Forecast: ${g.forecastNext7Days} ${g.product.unit} (Units sold: ${g.current7DaysUnits.toInt()} vs ${g.previous7DaysUnits.toInt()})',
              style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyReportCard(MonthlyReportResult report) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${report.year} - Month ${report.month} Financials',
              style: AppTextStyles.titleMedium,
            ),
            const SizedBox(height: 10),
            Text(report.explanation, style: AppTextStyles.bodyMedium),
            const Divider(height: 24),
            _metricRow('Total Revenue', CurrencyFormatter.format(report.revenue)),
            _metricRow('Product Cost (COGS)', CurrencyFormatter.format(report.cogs)),
            _metricRow('Operating Expenses', CurrencyFormatter.format(report.expensesTotal)),
            const SizedBox(height: 6),
            _metricRow(
              'Estimated Net Profit',
              CurrencyFormatter.format(report.estimatedProfit),
              isHighlighted: true,
              valueColor: report.estimatedProfit >= 0 ? AppColors.primaryDark : AppColors.alertRed,
            ),
            if (report.topProducts.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Top Products Sold:', style: AppTextStyles.bodySmall),
              const SizedBox(height: 6),
              ...report.topProducts.map(
                (p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('• ${p.product.name}', style: AppTextStyles.bodySmall),
                      Text(
                        '${p.unitsSold.toInt()} ${p.product.unit} (${CurrencyFormatter.format(p.revenue)})',
                        style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metricRow(String label, String value, {bool isHighlighted = false, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: isHighlighted ? AppTextStyles.titleMedium : AppTextStyles.bodyMedium),
          Text(
            value,
            style: isHighlighted
                ? AppTextStyles.titleLarge.copyWith(color: valueColor ?? AppColors.primaryDark)
                : AppTextStyles.titleMedium.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primaryGreen),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;
  const _EmptyCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Text(message, style: AppTextStyles.bodyMedium),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String error;
  const _ErrorCard({required this.error});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.alertRedLight,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          'Error loading insights: $error',
          style: const TextStyle(color: AppColors.alertRed),
        ),
      ),
    );
  }
}
