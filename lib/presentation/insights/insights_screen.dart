import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/ui_strings.dart';
import '../../domain/services/domain_providers.dart';
import '../../domain/services/metrics_service.dart';
import '../shell/app_shell.dart';
import 'insights_voice_notifier.dart';
import 'widgets/best_sellers_card.dart';
import 'widgets/category_sales_donut_card.dart';
import 'widgets/demand_forecast_card.dart';
import 'widgets/insights_header.dart';
import 'widgets/insights_hero_card.dart';
import 'widgets/sales_trend_card.dart';
import 'widgets/slow_movers_card.dart';
import 'widgets/top_suggestions_card.dart';

/// Redesigned Insights screen (D5):
/// 1. Header with period chips and wrapping Explain all button
/// 2. Hero card (navy gradient) with total sales, trend, and 3 mini stats
/// 3. Sales trend card with smooth curved line chart and touch tooltip
/// 4. Sales by category donut chart (fl_chart PieChart) with centered total & legend
/// 5. Top products ranked list with rank badges and progress bars
/// 6. Smart recommendations / suggestions card
/// 7. Slow movers & discounts card
/// 8. Next-week demand forecast card
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.insightsTitle),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh data',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _refreshAll(ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: theme.colorScheme.primary,
        onRefresh: () async {
          _refreshAll(ref);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, kNavBarBottomPadding),
          children: const [
            // 1. Header with Period Filter & Explain All button
            InsightsHeader(),
            SizedBox(height: 16),

            // 2. Hero Card: Period sales total, trend chip, 3 mini stats
            InsightsHeroCard(),
            SizedBox(height: 16),

            // 3. 7-Day Sales Trend Line Chart
            SalesTrendCard(),
            SizedBox(height: 16),

            // 4. NEW: Sales by Category Donut Chart
            CategorySalesDonutCard(),
            SizedBox(height: 16),

            // 5. Best Sellers: Top products ranked list with thin progress bars
            BestSellersCard(),
            SizedBox(height: 16),

            // 6. Smart Recommendations
            TopSuggestionsCard(),
            SizedBox(height: 16),

            // 7. Slow Movers & Discounts
            SlowMoversCard(),
            SizedBox(height: 16),

            // 8. Next-Week Demand Forecast
            DemandForecastCard(),
          ],
        ),
      ),
    );
  }

  void _refreshAll(WidgetRef ref) {
    ref.invalidate(allProductsStreamProvider);
    ref.invalidate(allSalesStreamProvider);
    ref.invalidate(allSaleItemsStreamProvider);
    ref.invalidate(allExpensesStreamProvider);
    ref.invalidate(businessSuggestionsProvider);
    ref.invalidate(salesComparisonProvider);
    ref.invalidate(sevenDaySalesTrendProvider);
    ref.invalidate(bestSellersInsightsProvider);
    ref.invalidate(categorySalesSharesProvider);
    ref.invalidate(insightsPeriodMetricsProvider);
    ref.invalidate(slowMoverDiscountsProvider);
    ref.invalidate(demandForecastsProvider);
    ref.read(insightsVoiceNotifierProvider.notifier).stop();
  }
}
