import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/providers.dart';
import '../analytics/category_sales_helper.dart';
import '../models/models.dart';
import 'analytics_service.dart';
import 'discount_service.dart';
import 'metrics_service.dart';
import 'purchase_draft_service.dart';
import 'reorder_service.dart';
import 'suggestions_service.dart';

/// Analytics service singleton provider
final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return const AnalyticsService();
});

/// Reorder service provider
final reorderServiceProvider = Provider<ReorderService>((ref) {
  final analytics = ref.watch(analyticsServiceProvider);
  return ReorderService(analyticsService: analytics);
});

/// Discount service provider
final discountServiceProvider = Provider<DiscountService>((ref) {
  final analytics = ref.watch(analyticsServiceProvider);
  return DiscountService(analyticsService: analytics);
});

/// Suggestions service provider
final suggestionsServiceProvider = Provider<SuggestionsService>((ref) {
  final analytics = ref.watch(analyticsServiceProvider);
  final reorder = ref.watch(reorderServiceProvider);
  final discount = ref.watch(discountServiceProvider);
  return SuggestionsService(
    analyticsService: analytics,
    reorderService: reorder,
    discountService: discount,
  );
});

/// Purchase draft service provider
final purchaseDraftServiceProvider = Provider<PurchaseDraftService>((ref) {
  return PurchaseDraftService(
    draftRepository: ref.watch(purchaseDraftRepositoryProvider),
    productRepository: ref.watch(productRepositoryProvider),
    salesRepository: ref.watch(salesRepositoryProvider),
    reorderService: ref.watch(reorderServiceProvider),
  );
});

/// Reactive Reorder Suggestions Batch
final reorderSuggestionsProvider = Provider<AsyncValue<ReorderSuggestionBatch>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);

  if (productsAsync.isLoading || salesAsync.isLoading || saleItemsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError) return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final now = DateTime.now();

  final reorderService = ref.watch(reorderServiceProvider);
  final batch = reorderService.suggestOrders(products, saleItems, sales, now);
  return AsyncValue.data(batch);
});

/// Reactive Slow Movers List
final slowMoversProvider = Provider<AsyncValue<List<SlowMoverItem>>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);

  if (productsAsync.isLoading || salesAsync.isLoading || saleItemsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError) return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final now = DateTime.now();

  final analytics = ref.watch(analyticsServiceProvider);
  final items = analytics.slowMovers(products, saleItems, sales, now);
  return AsyncValue.data(items);
});

/// Reactive Slow Mover Discounts Summary
final slowMoverDiscountsProvider = Provider<AsyncValue<DiscountAnalysisSummary>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);

  if (productsAsync.isLoading || salesAsync.isLoading || saleItemsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError) return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final now = DateTime.now();

  final discount = ref.watch(discountServiceProvider);
  final summary = discount.analyzeSlowMovers(products, saleItems, sales, now);
  return AsyncValue.data(summary);
});

/// Reactive Top Growth Products
final topGrowthProductsProvider = Provider<AsyncValue<List<GrowthProduct>>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);

  if (productsAsync.isLoading || salesAsync.isLoading || saleItemsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError) return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final now = DateTime.now();

  final analytics = ref.watch(analyticsServiceProvider);
  final items = analytics.topGrowthProducts(products, saleItems, sales, now, limit: 5);
  return AsyncValue.data(items);
});

/// Reactive Sales Comparisons (Today vs Yesterday, Week vs Week, Month vs Month)
final salesComparisonProvider = Provider<AsyncValue<PeriodComparisons>>((ref) {
  final salesAsync = ref.watch(allSalesStreamProvider);

  if (salesAsync.isLoading) return const AsyncValue.loading();
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);

  final sales = salesAsync.value ?? [];
  final now = DateTime.now();

  final analytics = ref.watch(analyticsServiceProvider);
  final comparisons = analytics.salesComparison(sales, now);
  return AsyncValue.data(comparisons);
});

/// Reactive Current Month Financial & Inventory Report
final monthlyReportProvider = Provider<AsyncValue<MonthlyReportResult>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);
  final expensesAsync = ref.watch(allExpensesStreamProvider);

  if (productsAsync.isLoading || salesAsync.isLoading || saleItemsAsync.isLoading || expensesAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError) return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);
  if (expensesAsync.hasError) return AsyncValue.error(expensesAsync.error!, expensesAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final expenses = expensesAsync.value ?? [];
  final now = DateTime.now();

  final analytics = ref.watch(analyticsServiceProvider);
  final report = analytics.monthlyReport(
    products,
    saleItems,
    sales,
    expenses,
    year: now.year,
    month: now.month,
  );
  return AsyncValue.data(report);
});

/// Reactive Current Day Operational Report
final dailyReportProvider = Provider<AsyncValue<DailyReportResult>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);
  final expensesAsync = ref.watch(allExpensesStreamProvider);

  if (productsAsync.isLoading || salesAsync.isLoading || saleItemsAsync.isLoading || expensesAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError) return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);
  if (expensesAsync.hasError) return AsyncValue.error(expensesAsync.error!, expensesAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final expenses = expensesAsync.value ?? [];
  final now = DateTime.now();

  final analytics = ref.watch(analyticsServiceProvider);
  final report = analytics.dailyReport(
    products,
    saleItems,
    sales,
    expenses,
    now,
  );
  return AsyncValue.data(report);
});

/// Reactive Unified Business Partner Actionable Suggestions
final businessSuggestionsProvider = Provider<AsyncValue<List<BusinessSuggestion>>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);

  if (productsAsync.isLoading || salesAsync.isLoading || saleItemsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError) return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final now = DateTime.now();

  final suggestionsService = ref.watch(suggestionsServiceProvider);
  final list = suggestionsService.generateSuggestions(products, saleItems, sales, now);
  return AsyncValue.data(list);
});

/// Reactive 7-Day Sales Trend Line Chart Data
final sevenDaySalesTrendProvider = Provider<AsyncValue<SevenDaySalesTrend>>((ref) {
  final salesAsync = ref.watch(allSalesStreamProvider);

  if (salesAsync.isLoading) return const AsyncValue.loading();
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);

  final sales = salesAsync.value ?? [];
  final now = DateTime.now();

  final analytics = ref.watch(analyticsServiceProvider);
  final trend = analytics.sevenDaySalesTrend(sales, now);
  return AsyncValue.data(trend);
});

/// Days filter state for Insights Best Sellers (7 days vs 30 days)
class InsightsBestSellerDaysNotifier extends Notifier<int> {
  @override
  int build() => 7;

  void setDays(int days) => state = days;
}

final insightsBestSellerDaysProvider =
    NotifierProvider<InsightsBestSellerDaysNotifier, int>(
  () => InsightsBestSellerDaysNotifier(),
);

/// Toggle filter state for Insights Best Sellers (Units vs Revenue)
class InsightsBestSellerByRevenueNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void setByRevenue(bool val) => state = val;
}

final insightsBestSellerByRevenueProvider =
    NotifierProvider<InsightsBestSellerByRevenueNotifier, bool>(
  () => InsightsBestSellerByRevenueNotifier(),
);

/// Reactive Best Sellers for Insights Screen driven by period and metric filters
final bestSellersInsightsProvider = Provider<AsyncValue<List<BestSellerItem>>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);

  if (productsAsync.isLoading || salesAsync.isLoading || saleItemsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError) return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final days = ref.watch(insightsBestSellerDaysProvider);
  final byRevenue = ref.watch(insightsBestSellerByRevenueProvider);

  final now = DateTime.now();
  final cutoff = now.subtract(Duration(days: days));

  final analytics = ref.watch(analyticsServiceProvider);
  final items = analytics.bestSellers(
    products,
    saleItems,
    sales,
    startDate: cutoff,
    endDate: now,
    limit: 5,
    byRevenue: byRevenue,
  );
  return AsyncValue.data(items);
});

/// Reactive Next-Week Demand Forecast for all products
final demandForecastsProvider = Provider<AsyncValue<List<ProductDemandForecast>>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);

  if (productsAsync.isLoading || salesAsync.isLoading || saleItemsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError) return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final now = DateTime.now();

  final analytics = ref.watch(analyticsServiceProvider);
  final items = analytics.demandForecasts(products, saleItems, sales, now, limit: 6);
  return AsyncValue.data(items);
});

/// Reactive Category Sales Share driven by insights period filter (7 vs 30 days)
final categorySalesSharesProvider =
    Provider<AsyncValue<List<CategorySalesShare>>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);

  if (productsAsync.isLoading ||
      salesAsync.isLoading ||
      saleItemsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (productsAsync.hasError) {
    return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  }
  if (salesAsync.hasError) {
    return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  }
  if (saleItemsAsync.hasError) {
    return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);
  }

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final days = ref.watch(insightsBestSellerDaysProvider);

  final now = DateTime.now();
  final cutoff = now.subtract(Duration(days: days));

  final shares = CategorySalesCalculator.computeCategoryShares(
    saleItems: saleItems,
    products: products,
    sales: sales,
    startDate: cutoff,
    endDate: now,
  );
  return AsyncValue.data(shares);
});

/// Aggregated period metrics for the Insights Hero Card
class InsightsPeriodMetrics {
  final double totalSales;
  final double previousPeriodSales;
  final double growthPercentage;
  final double averageDailySales;
  final String topSellerName;

  const InsightsPeriodMetrics({
    required this.totalSales,
    required this.previousPeriodSales,
    required this.growthPercentage,
    required this.averageDailySales,
    required this.topSellerName,
  });
}

/// Reactive Period Metrics for Insights Hero Card
final insightsPeriodMetricsProvider =
    Provider<AsyncValue<InsightsPeriodMetrics>>((ref) {
  final salesAsync = ref.watch(allSalesStreamProvider);
  final bestSellersAsync = ref.watch(bestSellersInsightsProvider);
  final days = ref.watch(insightsBestSellerDaysProvider);

  if (salesAsync.isLoading || bestSellersAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (salesAsync.hasError) {
    return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  }

  final sales = salesAsync.value ?? [];
  final now = DateTime.now();
  final currentCutoff = now.subtract(Duration(days: days));
  final prevCutoff = now.subtract(Duration(days: days * 2));

  double currentTotal = 0.0;
  double previousTotal = 0.0;

  for (final sale in sales) {
    final date = sale.createdAt;
    if (date.isAfter(currentCutoff) && !date.isAfter(now)) {
      currentTotal += sale.totalAmount;
    } else if (date.isAfter(prevCutoff) && !date.isAfter(currentCutoff)) {
      previousTotal += sale.totalAmount;
    }
  }

  final growth = previousTotal > 0
      ? ((currentTotal - previousTotal) / previousTotal) * 100.0
      : (currentTotal > 0 ? 100.0 : 0.0);

  final avgDaily = days > 0 ? currentTotal / days : 0.0;

  final bestSellers = bestSellersAsync.value ?? [];
  final topSeller = bestSellers.isNotEmpty ? bestSellers.first.product.name : 'None';

  return AsyncValue.data(
    InsightsPeriodMetrics(
      totalSales: currentTotal,
      previousPeriodSales: previousTotal,
      growthPercentage: growth,
      averageDailySales: avgDaily,
      topSellerName: topSeller,
    ),
  );
});
