import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/services/domain_providers.dart';
import '../../domain/services/metrics_service.dart';
import 'insights_voice_notifier.dart';
import 'widgets/best_sellers_card.dart';
import 'widgets/demand_forecast_card.dart';
import 'widgets/insights_header.dart';
import 'widgets/sales_comparison_card.dart';
import 'widgets/sales_trend_card.dart';
import 'widgets/slow_movers_card.dart';
import 'widgets/top_suggestions_card.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.surfaceCardAlt,
      appBar: AppBar(
        title: const Text('Business Insights'),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh data',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.textPrimary),
            onPressed: () => _refreshAll(ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primaryGreen,
        onRefresh: () async {
          _refreshAll(ref);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: const [
            // 1. Header with Period Filter & Explain Everything button
            InsightsHeader(),
            SizedBox(height: 16),

            // 2. Top Suggestions Card (ranked top 3 with priority & Tanglish explanation)
            TopSuggestionsCard(),
            SizedBox(height: 16),

            // 3. Sales Comparison (Today vs Yesterday, Week vs Week, Month vs Month)
            SalesComparisonCard(),
            SizedBox(height: 16),

            // 4. 7-Day Sales Trend Line Chart (fl_chart, weekday labels, today highlighted)
            SalesTrendCard(),
            SizedBox(height: 16),

            // 5. Best Sellers (Top 5 horizontal bars, toggle units vs revenue)
            BestSellersCard(),
            SizedBox(height: 16),

            // 6. Slow Movers & Discounts (Product, stock, locked capital, 5% discount evaluation)
            SlowMoversCard(),
            SizedBox(height: 16),

            // 7. Next-Week Demand Forecast (Top 6 products, trend arrows, days of stock, Rising badge)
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
    ref.invalidate(slowMoverDiscountsProvider);
    ref.invalidate(demandForecastsProvider);
    ref.read(insightsVoiceNotifierProvider.notifier).stop();
  }
}
