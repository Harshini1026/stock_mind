import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/providers.dart';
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
