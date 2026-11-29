import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/providers.dart';
import '../voice/voice_models.dart';

/// Single point for 7-day sales charts
class DailySalesPoint {
  final DateTime date;
  final double amount;
  final String dayLabel; // e.g., 'Mon', 'Tue'
  final bool isToday;

  const DailySalesPoint({
    required this.date,
    required this.amount,
    required this.dayLabel,
    this.isToday = false,
  });

  @override
  String toString() => '$dayLabel: $amount';
}

/// Transaction with precomputed line items count for the dashboard
class RecentTransactionItem {
  final Sale sale;
  final int itemCount;

  const RecentTransactionItem({
    required this.sale,
    required this.itemCount,
  });
}

/// Comprehensive reactive dashboard metrics
class DashboardMetrics {
  final double todaySales;
  final double yesterdaySales;
  final double totalRevenue;
  final double todayEstimatedProfit;
  final int totalProducts;
  final int lowStockCount;
  final List<DailySalesPoint> salesLast7Days;
  final List<RecentTransactionItem> recentTransactions;
  final LocalizedText localizedSummary;
  final String aiSummary;

  const DashboardMetrics({
    required this.todaySales,
    required this.yesterdaySales,
    required this.totalRevenue,
    required this.todayEstimatedProfit,
    required this.totalProducts,
    required this.lowStockCount,
    required this.salesLast7Days,
    required this.recentTransactions,
    required this.localizedSummary,
    required this.aiSummary,
  });
}

/// Pure business logic & calculations for grocery metrics
class MetricsService {
  MetricsService._();

  /// Calculate total sales amount for a specific calendar date (ignores time)
  static double calculateDaySales(List<Sale> sales, DateTime targetDate) {
    if (sales.isEmpty) return 0.0;
    double sum = 0.0;
    for (final sale in sales) {
      if (isSameDay(sale.createdAt, targetDate)) {
        sum += sale.totalAmount;
      }
    }
    return sum;
  }

  /// Check if two DateTimes belong to the same calendar day
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Calculate total revenue across all sales
  static double calculateTotalRevenue(List<Sale> sales) {
    if (sales.isEmpty) return 0.0;
    return sales.fold<double>(0.0, (acc, s) => acc + s.totalAmount);
  }

  /// Calculate today's Cost of Goods Sold (COGS) from today's sale items
  static double calculateCostOfGoodsSold(List<SaleItem> saleItems) {
    if (saleItems.isEmpty) return 0.0;
    return saleItems.fold<double>(0.0, (acc, item) => acc + (item.unitCost * item.quantity));
  }

  /// Calculate daily share of expenses based on a window (default 30 days)
  /// Safely handles empty lists and zero/negative days.
  static double calculateDailyExpenseShare(List<Expense> expenses, {int dayWindow = 30}) {
    if (expenses.isEmpty || dayWindow <= 0) return 0.0;
    final totalExpenses = expenses.fold<double>(0.0, (acc, e) => acc + e.amount);
    return totalExpenses / dayWindow;
  }

  /// Today estimated profit:
  /// todaySales - todayCOGS - dailyExpenseShare
  static double calculateEstimatedProfit({
    required double todaySales,
    required double todayCostOfGoods,
    required double dailyExpenseShare,
  }) {
    return todaySales - todayCostOfGoods - dailyExpenseShare;
  }

  /// Generate 7 consecutive days of sales points (oldest to newest, ending on referenceDate)
  /// Days without sales have an amount of 0.0.
  static List<DailySalesPoint> calculateLast7DaysSales(
    List<Sale> sales,
    DateTime referenceDate,
  ) {
    final points = <DailySalesPoint>[];
    final normalizedToday = DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    final weekdayFormatter = DateFormat('E');

    for (int i = 6; i >= 0; i--) {
      final day = normalizedToday.subtract(Duration(days: i));
      final dayAmount = calculateDaySales(sales, day);
      final isCurrentDay = i == 0;

      points.add(DailySalesPoint(
        date: day,
        amount: dayAmount,
        dayLabel: weekdayFormatter.format(day),
        isToday: isCurrentDay,
      ));
    }

    return points;
  }

  /// Check if a product is low stock (stock <= safetyStock)
  static bool isLowStock(Product product) {
    return product.stock <= product.safetyStock;
  }

  /// Filter all low-stock products from a product list
  static List<Product> filterLowStock(List<Product> products) {
    return products.where(isLowStock).toList();
  }

  /// Check if a product is expiring within the specified days (and not already expired)
  static bool isExpiringSoon(Product product, DateTime referenceDate, {int withinDays = 10}) {
    if (product.expiryDate == null) return false;
    final todayStart = DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    final expiry = product.expiryDate!;

    // Not yet expired (expiry is today or in future)
    final notExpired = !expiry.isBefore(todayStart);
    // Within withinDays limit (inclusive of that day)
    final threshold = todayStart.add(Duration(days: withinDays, hours: 23, minutes: 59, seconds: 59));
    final isWithinThreshold = expiry.isBefore(threshold) || expiry.isAtSameMomentAs(threshold);

    return notExpired && isWithinThreshold;
  }

  /// Check if a product has already expired
  static bool isExpired(Product product, DateTime referenceDate) {
    if (product.expiryDate == null) return false;
    final todayStart = DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    return product.expiryDate!.isBefore(todayStart);
  }

  /// Days until expiration (negative if expired, null if no expiry date)
  static int? daysUntilExpiry(Product product, DateTime referenceDate) {
    if (product.expiryDate == null) return null;
    final todayStart = DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    final expiryStart = DateTime(
      product.expiryDate!.year,
      product.expiryDate!.month,
      product.expiryDate!.day,
    );
    return expiryStart.difference(todayStart).inDays;
  }

  /// Filter products expiring within withinDays (not yet expired)
  static List<Product> filterExpiringSoon(List<Product> products, DateTime referenceDate, {int withinDays = 10}) {
    return products.where((p) => isExpiringSoon(p, referenceDate, withinDays: withinDays)).toList();
  }

  /// Filter products that have already expired
  static List<Product> filterExpired(List<Product> products, DateTime referenceDate) {
    return products.where((p) => isExpired(p, referenceDate)).toList();
  }

  /// Generate localized AI Daily Summary sentence using bilingual LocalizedText:
  /// en: "Today's sales: ₹8.5K (12% higher than yesterday).\n3 products low on stock."
  /// ta: "இன்றைய விற்பனை ₹8.5K (நேற்றை விட 12% அதிகம்).\n3 பொருட்கள் குறைந்த ஸ்டாக்கில் உள்ளன."
  static LocalizedText generateAiSummary({
    required double todaySales,
    required double yesterdaySales,
    required int lowStockCount,
  }) {
    final todayFormatted = todaySales.toInrCompact();
    LocalizedText salesComparison;

    if (yesterdaySales > 0) {
      final diff = todaySales - yesterdaySales;
      final percentage = ((diff.abs() / yesterdaySales) * 100).round();

      if (todaySales > yesterdaySales) {
        salesComparison = LocalizedText(
          en: "Today's sales: $todayFormatted ($percentage% higher than yesterday).",
          ta: 'இன்றைய விற்பனை $todayFormatted (நேற்றை விட $percentage% அதிகம்).',
        );
      } else if (todaySales < yesterdaySales) {
        salesComparison = LocalizedText(
          en: "Today's sales: $todayFormatted ($percentage% lower than yesterday).",
          ta: 'இன்றைய விற்பனை $todayFormatted (நேற்றை விட $percentage% குறைவு).',
        );
      } else {
        salesComparison = LocalizedText(
          en: "Today's sales: $todayFormatted (same as yesterday).",
          ta: 'இன்றைய விற்பனை $todayFormatted (நேற்றைய விற்பனைக்கு சமம்).',
        );
      }
    } else {
      salesComparison = LocalizedText(
        en: "Today's sales: $todayFormatted.",
        ta: 'இன்றைய விற்பனை $todayFormatted.',
      );
    }

    LocalizedText stockNote;
    if (lowStockCount > 0) {
      stockNote = LocalizedText(
        en: '$lowStockCount products low on stock.',
        ta: '$lowStockCount பொருட்கள் குறைந்த ஸ்டாக்கில் உள்ளன.',
      );
    } else {
      stockNote = const LocalizedText(
        en: 'All stock levels are healthy.',
        ta: 'அனைத்து பொருட்களும் போதுமான ஸ்டாக்கில் உள்ளன.',
      );
    }

    return LocalizedText(
      en: '${salesComparison.en}\n${stockNote.en}',
      ta: '${salesComparison.ta}\n${stockNote.ta}',
    );
  }
}

// ==========================================
// RIVERPOD METRICS PROVIDERS
// ==========================================

/// Stream of all sales
final allSalesStreamProvider = StreamProvider<List<Sale>>((ref) {
  return ref.watch(salesRepositoryProvider).watchAllSales();
});

/// Stream of all sale items
final allSaleItemsStreamProvider = StreamProvider<List<SaleItem>>((ref) {
  return ref.watch(salesRepositoryProvider).watchAllSaleItems();
});

/// Stream of all products
final allProductsStreamProvider = StreamProvider<List<Product>>((ref) {
  return ref.watch(productRepositoryProvider).watchAllProducts();
});

/// Stream of all expenses
final allExpensesStreamProvider = StreamProvider<List<Expense>>((ref) {
  return ref.watch(expenseRepositoryProvider).watchAllExpenses();
});

/// Main reactive dashboard metrics provider, combines sales, products, expenses, and items
final dashboardMetricsProvider = Provider<AsyncValue<DashboardMetrics>>((ref) {
  final salesAsync = ref.watch(allSalesStreamProvider);
  final productsAsync = ref.watch(allProductsStreamProvider);
  final expensesAsync = ref.watch(allExpensesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);

  // If any are loading or have errors, propagate cleanly
  if (salesAsync.isLoading || productsAsync.isLoading || expensesAsync.isLoading || saleItemsAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (salesAsync.hasError) return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (productsAsync.hasError) return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (expensesAsync.hasError) return AsyncValue.error(expensesAsync.error!, expensesAsync.stackTrace!);
  if (saleItemsAsync.hasError) return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);

  final sales = salesAsync.value ?? [];
  final products = productsAsync.value ?? [];
  final expenses = expensesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));

  final todaySales = MetricsService.calculateDaySales(sales, today);
  final yesterdaySales = MetricsService.calculateDaySales(sales, yesterday);
  final totalRevenue = MetricsService.calculateTotalRevenue(sales);

  // Filter sale items belonging to sales made today
  final todaySaleIds = sales
      .where((s) => MetricsService.isSameDay(s.createdAt, today))
      .map((s) => s.id)
      .toSet();
  final todaySaleItems = saleItems.where((item) => todaySaleIds.contains(item.saleId)).toList();
  final todayCogs = MetricsService.calculateCostOfGoodsSold(todaySaleItems);

  final dailyExpenseShare = MetricsService.calculateDailyExpenseShare(expenses, dayWindow: 30);
  final todayEstimatedProfit = MetricsService.calculateEstimatedProfit(
    todaySales: todaySales,
    todayCostOfGoods: todayCogs,
    dailyExpenseShare: dailyExpenseShare,
  );

  final lowStockProducts = MetricsService.filterLowStock(products);
  final salesLast7Days = MetricsService.calculateLast7DaysSales(sales, today);

  // Build item count map for sales
  final saleItemCountMap = <int, int>{};
  for (final item in saleItems) {
    saleItemCountMap[item.saleId] = (saleItemCountMap[item.saleId] ?? 0) + item.quantity.toInt();
  }

  // Latest 10 sales
  final sortedSales = List<Sale>.from(sales)..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final recentTransactions = sortedSales.take(10).map((sale) {
    return RecentTransactionItem(
      sale: sale,
      itemCount: saleItemCountMap[sale.id] ?? 1,
    );
  }).toList();

  final locSummary = MetricsService.generateAiSummary(
    todaySales: todaySales,
    yesterdaySales: yesterdaySales,
    lowStockCount: lowStockProducts.length,
  );

  return AsyncValue.data(
    DashboardMetrics(
      todaySales: todaySales,
      yesterdaySales: yesterdaySales,
      totalRevenue: totalRevenue,
      todayEstimatedProfit: todayEstimatedProfit,
      totalProducts: products.length,
      lowStockCount: lowStockProducts.length,
      salesLast7Days: salesLast7Days,
      recentTransactions: recentTransactions,
      localizedSummary: locSummary,
      aiSummary: locSummary.en,
    ),
  );
});
