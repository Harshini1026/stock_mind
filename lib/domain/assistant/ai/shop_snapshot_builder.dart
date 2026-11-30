import 'dart:convert';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/expense_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/sales_repository.dart';
import '../../services/analytics_service.dart';
import '../../services/reorder_service.dart';
import '../../services/suggestions_service.dart';

/// Represents a compiled, compact JSON snapshot of the shop state.
class ShopSnapshot {
  final Map<String, dynamic> data;
  final String jsonString;
  final int byteSize;
  final DateTime createdAt;

  const ShopSnapshot({
    required this.data,
    required this.jsonString,
    required this.byteSize,
    required this.createdAt,
  });

  @override
  String toString() =>
      'ShopSnapshot(size: $byteSize bytes, created: ${createdAt.toIso8601String()})';
}

/// Builds a deterministic, pure-Dart business snapshot under ~6 KB JSON.
class ShopSnapshotBuilder {
  final ProductRepository productRepository;
  final SalesRepository salesRepository;
  final ExpenseRepository expenseRepository;
  final AnalyticsService analyticsService;
  final ReorderService reorderService;
  final SuggestionsService suggestionsService;

  ShopSnapshot? _cachedSnapshot;
  DateTime? _cachedTime;
  static const Duration _cacheDuration = Duration(seconds: 10);

  ShopSnapshotBuilder({
    required this.productRepository,
    required this.salesRepository,
    required this.expenseRepository,
    this.analyticsService = const AnalyticsService(),
    this.reorderService = const ReorderService(),
    this.suggestionsService = const SuggestionsService(),
  });

  /// Invalidates current snapshot cache when database records change.
  void invalidateCache() {
    _cachedSnapshot = null;
    _cachedTime = null;
  }

  /// Builds or returns cached compact snapshot.
  Future<ShopSnapshot> build({
    String shopName = 'StockMind Grocery',
    bool forceRefresh = false,
  }) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _cachedSnapshot != null &&
        _cachedTime != null &&
        now.difference(_cachedTime!) < _cacheDuration) {
      return _cachedSnapshot!;
    }

    final products = await productRepository.getAllProducts();
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;
    final expenses = await expenseRepository.getAllExpenses();

    final snapshotMap = _generateSnapshotMap(
      products: products,
      sales: sales,
      saleItems: saleItems,
      expenses: expenses,
      shopName: shopName,
      now: now,
    );

    final jsonString = jsonEncode(snapshotMap);
    final byteSize = utf8.encode(jsonString).length;

    final snapshot = ShopSnapshot(
      data: snapshotMap,
      jsonString: jsonString,
      byteSize: byteSize,
      createdAt: now,
    );

    _cachedSnapshot = snapshot;
    _cachedTime = now;
    return snapshot;
  }

  Map<String, dynamic> _generateSnapshotMap({
    required List<Product> products,
    required List<Sale> sales,
    required List<SaleItem> saleItems,
    required List<Expense> expenses,
    required String shopName,
    required DateTime now,
  }) {
    // String formatRupees(num val) => '₹${val.toStringAsFixed(val % 1 == 0 ? 0 : 2)}';
    String formatRoundRupees(num val) => '₹${val.round()}';

    // 1. Header
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final productMap = {for (final p in products) p.id: p};

    // 2. Sales Summaries helper
    ({DateTime start, DateTime end}) getPeriodRange(String period) {
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

      switch (period) {
        case 'yesterday':
          final yStart = todayStart.subtract(const Duration(days: 1));
          final yEnd = DateTime(yStart.year, yStart.month, yStart.day, 23, 59, 59);
          return (start: yStart, end: yEnd);
        case 'this_week':
          final start = todayStart.subtract(Duration(days: todayStart.weekday - 1));
          return (start: start, end: todayEnd);
        case 'last_week':
          final thisWeekMon = todayStart.subtract(Duration(days: todayStart.weekday - 1));
          final lastWeekMon = thisWeekMon.subtract(const Duration(days: 7));
          final lastWeekSun = DateTime(thisWeekMon.year, thisWeekMon.month, thisWeekMon.day - 1, 23, 59, 59);
          return (start: lastWeekMon, end: lastWeekSun);
        case 'this_month':
          final start = DateTime(now.year, now.month, 1);
          return (start: start, end: todayEnd);
        case 'last_month':
          final firstDayThisMonth = DateTime(now.year, now.month, 1);
          final lastDayPrevMonth = firstDayThisMonth.subtract(const Duration(days: 1));
          final start = DateTime(lastDayPrevMonth.year, lastDayPrevMonth.month, 1);
          final end = DateTime(lastDayPrevMonth.year, lastDayPrevMonth.month, lastDayPrevMonth.day, 23, 59, 59);
          return (start: start, end: end);
        case 'last_7_days':
          final start = todayStart.subtract(const Duration(days: 7));
          return (start: start, end: todayEnd);
        case 'last_30_days':
          final start = todayStart.subtract(const Duration(days: 30));
          return (start: start, end: todayEnd);
        case 'today':
        default:
          return (start: todayStart, end: todayEnd);
      }
    }

    Map<String, dynamic> computeSummary(String period) {
      final range = getPeriodRange(period);
      final periodSales = sales.where((s) => !s.createdAt.isBefore(range.start) && !s.createdAt.isAfter(range.end)).toList();
      final periodSaleIds = periodSales.map((s) => s.id).toSet();
      final periodItems = saleItems.where((i) => periodSaleIds.contains(i.saleId)).toList();
      final periodExpenses = expenses.where((e) => !e.date.isBefore(range.start) && !e.date.isAfter(range.end)).toList();

      final rev = periodSales.fold<double>(0.0, (sum, s) => sum + s.totalAmount);
      double cogs = 0.0;
      for (final item in periodItems) {
        final p = productMap[item.productId];
        final cost = p?.costPrice ?? (item.unitPrice * 0.75);
        cogs += cost * item.quantity;
      }
      final exp = periodExpenses.fold<double>(0.0, (sum, e) => sum + e.amount);
      final prof = rev - cogs - exp;

      return {
        'revenue': rev.round(),
        'revenueDisplay': formatRoundRupees(rev),
        'productCost': cogs.round(),
        'productCostDisplay': formatRoundRupees(cogs),
        'expenses': exp.round(),
        'expensesDisplay': formatRoundRupees(exp),
        'profit': prof.round(),
        'profitDisplay': formatRoundRupees(prof),
        'billsCount': periodSales.length,
        'billsDisplay': '${periodSales.length} bills',
      };
    }

    final salesSummaries = {
      'today': computeSummary('today'),
      'yesterday': computeSummary('yesterday'),
      'this_week': computeSummary('this_week'),
      'last_week': computeSummary('last_week'),
      'this_month': computeSummary('this_month'),
      'last_month': computeSummary('last_month'),
      'last_7_days': computeSummary('last_7_days'),
      'last_30_days': computeSummary('last_30_days'),
    };

    // 3. Top 5 Products by Units and Revenue (7d and 30d)
    List<Map<String, dynamic>> getTopSelling(int days, bool byUnits) {
      final cutoff = now.subtract(Duration(days: days));
      final salesMap = {for (final s in sales) s.id: s.createdAt};
      final itemMap = <int, ({double units, double revenue})>{};

      for (final item in saleItems) {
        final date = salesMap[item.saleId];
        if (date == null || date.isBefore(cutoff) || date.isAfter(now)) continue;
        final curr = itemMap[item.productId] ?? (units: 0.0, revenue: 0.0);
        final itemRevenue = item.quantity * item.unitPrice;
        itemMap[item.productId] = (
          units: curr.units + item.quantity,
          revenue: curr.revenue + itemRevenue,
        );
      }

      final list = itemMap.entries.map((e) {
        final p = productMap[e.key];
        return {
          'name': p?.name ?? 'Product #${e.key}',
          'unit': p?.unit ?? 'pcs',
          'units': e.value.units.round(),
          'unitsDisplay': '${e.value.units.toInt()} ${p?.unit ?? "pcs"}',
          'revenue': e.value.revenue.round(),
          'revenueDisplay': formatRoundRupees(e.value.revenue),
        };
      }).toList();

      if (byUnits) {
        list.sort((a, b) => (b['units'] as int).compareTo(a['units'] as int));
      } else {
        list.sort((a, b) => (b['revenue'] as int).compareTo(a['revenue'] as int));
      }
      return list.take(5).toList();
    }

    final top5 = {
      'units7d': getTopSelling(7, true),
      'revenue7d': getTopSelling(7, false),
      'units30d': getTopSelling(30, true),
      'revenue30d': getTopSelling(30, false),
    };

    // 4. Slow Movers (top 5) with locked capital & safe discount
    final slowMoversAnalysis = analyticsService.slowMovers(products, saleItems, sales, now);
    final slowMovers = slowMoversAnalysis.take(5).map((sm) {
      final lockedCapital = sm.product.stock * sm.product.costPrice;
      final safeDiscount = sm.product.sellingPrice > sm.product.costPrice ? 5 : 0;
      return {
        'name': sm.product.name,
        'stock': sm.currentStock.round(),
        'stockDisplay': '${sm.currentStock.toInt()} ${sm.product.unit}',
        'lockedCapital': lockedCapital.round(),
        'capitalDisplay': formatRoundRupees(lockedCapital),
        'safeDiscountPct': safeDiscount,
        'discountDisplay': safeDiscount > 0 ? '$safeDiscount% off' : '0% (at cost)',
      };
    }).toList();

    // 5. Low Stock Products
    final lowStockItems = products.where((p) => p.stock <= p.safetyStock).take(8).map((p) {
      final avg = analyticsService.averageDailySales(p.id, saleItems, sales, now);
      final daysLeft = avg > 0 ? (p.stock / avg).floor() : 99;
      final reorderQty = (p.safetyStock * 2 - p.stock).clamp(1.0, 999.0).ceil();
      return {
        'name': p.name,
        'stock': p.stock.round(),
        'stockDisplay': '${p.stock.toInt()} ${p.unit}',
        'safetyStock': p.safetyStock.round(),
        'safetyDisplay': '${p.safetyStock.toInt()} ${p.unit}',
        'dailyAvg': double.parse(avg.toStringAsFixed(1)),
        'daysLeft': daysLeft,
        'daysLeftDisplay': daysLeft > 30 ? '>30 days' : '$daysLeft days left',
        'suggestedReorder': reorderQty,
        'reorderDisplay': '$reorderQty ${p.unit}',
      };
    }).toList();

    // 6. Expiring Products
    final expiringCutoff = now.add(const Duration(days: 30));
    final expiringList = products
        .where((p) => p.expiryDate != null && p.expiryDate!.isBefore(expiringCutoff))
        .take(5)
        .map((p) {
          final diff = p.expiryDate!.difference(now).inDays;
          return {
            'name': p.name,
            'stock': p.stock.round(),
            'stockDisplay': '${p.stock.toInt()} ${p.unit}',
            'daysUntilExpiry': diff,
            'expiryDisplay': diff < 0 ? 'Expired' : 'Expires in $diff days',
          };
        })
        .toList();

    // 7. 7-Day Demand Forecast for Top 6 Products
    final demandForecast = products.take(6).map((p) {
      final forecast = analyticsService.forecastNext7Days(p, saleItems, sales, now);
      return {
        'name': p.name,
        'forecastUnits': forecast.forecastUnitsNext7Days,
        'forecastDisplay': '${forecast.forecastUnitsNext7Days} ${p.unit}',
        'trendPct': forecast.trendPercent.round(),
        'trendDisplay': '${forecast.trendPercent >= 0 ? "+" : ""}${forecast.trendPercent.round()}%',
      };
    }).toList();

    // 8. Compact Products Table (top catalog items)
    final productsTable = products.take(20).map((p) {
      final avg = analyticsService.averageDailySales(p.id, saleItems, sales, now);
      return {
        'name': p.name,
        'aliases': p.aliases,
        'unit': p.unit,
        'stock': p.stock.round(),
        'stockDisplay': '${p.stock.toInt()} ${p.unit}',
        'safetyStock': p.safetyStock.round(),
        'sellPrice': p.sellingPrice.round(),
        'priceDisplay': formatRoundRupees(p.sellingPrice),
        'costPrice': p.costPrice.round(),
        'costDisplay': formatRoundRupees(p.costPrice),
        'dailySales': double.parse(avg.toStringAsFixed(1)),
      };
    }).toList();

    // 9. Recent 5 Sales
    final recentSales = sales.take(5).map((s) {
      return {
        'id': s.id,
        'total': s.totalAmount.round(),
        'totalDisplay': formatRoundRupees(s.totalAmount),
        'time': '${s.createdAt.hour.toString().padLeft(2, '0')}:${s.createdAt.minute.toString().padLeft(2, '0')}',
      };
    }).toList();

    // 10. Expenses by Category for This Month
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final monthExpenses = expenses.where((e) => !e.date.isBefore(thisMonthStart)).toList();
    final expenseMap = <String, double>{};
    for (final e in monthExpenses) {
      expenseMap[e.category] = (expenseMap[e.category] ?? 0.0) + e.amount;
    }
    final expensesByCategory = expenseMap.entries.map((e) {
      return {
        'category': e.key,
        'amount': e.value.round(),
        'amountDisplay': formatRoundRupees(e.value),
      };
    }).toList();

    // 11. Reorder Suggestions Batch
    final reorderBatch = reorderService.suggestOrders(products, saleItems, sales, now);
    final reorderSummary = {
      'totalCost': reorderBatch.totalEstimatedCost.round(),
      'totalCostDisplay': formatRoundRupees(reorderBatch.totalEstimatedCost),
      'itemsCount': reorderBatch.items.length,
      'items': reorderBatch.items.take(4).map((i) {
        return {
          'name': i.product.name,
          'qty': i.suggestedQuantity.round(),
          'qtyDisplay': '${i.suggestedQuantity.toInt()} ${i.product.unit}',
          'cost': i.estimatedLineCost.round(),
          'costDisplay': formatRoundRupees(i.estimatedLineCost),
        };
      }).toList(),
    };

    // 12. Top 3 Business Suggestions
    final rawSuggestions = suggestionsService.generateSuggestions(products, saleItems, sales, now);
    final top3Suggestions = rawSuggestions.take(3).map((s) {
      return {
        'title': s.title,
        'impact': s.explanation,
        'type': s.type.name,
      };
    }).toList();

    return {
      'shopName': shopName,
      'date': todayStr,
      'salesSummaries': salesSummaries,
      'topProducts': top5,
      'slowMovers': slowMovers,
      'lowStock': lowStockItems,
      'expiring': expiringList,
      'demandForecast': demandForecast,
      'products': productsTable,
      'recentSales': recentSales,
      'expensesByCategory': expensesByCategory,
      'reorders': reorderSummary,
      'suggestions': top3Suggestions,
    };
  }
}
