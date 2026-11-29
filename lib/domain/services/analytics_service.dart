import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/app_language.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../assistant/l10n/assistant_strings.dart';
import '../models/analytics_models.dart';
import '../models/discount_models.dart';
import '../voice/voice_models.dart';

/// Pure Dart business analytics and forecasting service.
/// All numbers and trend logic are calculated deterministically without AI/LLM.
class AnalyticsService {
  const AnalyticsService();

  /// Calculates average daily sales for a product over the last [days] (default 7).
  /// Safe against empty sales, missing products, and divide-by-zero.
  double averageDailySales(
    int productId,
    List<SaleItem> saleItems,
    List<Sale> sales,
    DateTime now, {
    int days = 7,
  }) {
    if (days <= 0) return 0.0;
    final cutoff = now.subtract(Duration(days: days));

    // Map sales to their creation time
    final salesMap = {for (final s in sales) s.id: s.createdAt};

    double totalUnits = 0.0;
    for (final item in saleItems) {
      if (item.productId != productId) continue;
      final createdAt = salesMap[item.saleId];
      if (createdAt != null && createdAt.isAfter(cutoff) && !createdAt.isAfter(now)) {
        totalUnits += item.quantity;
      }
    }

    return totalUnits / days;
  }

  /// Forecasts demand for the next 7 days based on 7-day average daily sales,
  /// rounded up, with a trend percent comparing the last 7 days against previous 7 days.
  ForecastResult forecastNext7Days(
    Product product,
    List<SaleItem> saleItems,
    List<Sale> sales,
    DateTime now,
  ) {
    final cutoff7Days = now.subtract(const Duration(days: 7));
    final cutoff14Days = now.subtract(const Duration(days: 14));
    final salesMap = {for (final s in sales) s.id: s.createdAt};

    double unitsLast7Days = 0.0;
    double unitsPrevious7Days = 0.0;

    for (final item in saleItems) {
      if (item.productId != product.id) continue;
      final createdAt = salesMap[item.saleId];
      if (createdAt == null) continue;

      if (createdAt.isAfter(cutoff7Days) && !createdAt.isAfter(now)) {
        unitsLast7Days += item.quantity;
      } else if (createdAt.isAfter(cutoff14Days) && !createdAt.isAfter(cutoff7Days)) {
        unitsPrevious7Days += item.quantity;
      }
    }

    final avgDaily = unitsLast7Days / 7.0;
    final forecastUnits = (avgDaily * 7.0).ceil();

    double trendPercent = 0.0;
    if (unitsPrevious7Days > 0) {
      trendPercent = ((unitsLast7Days - unitsPrevious7Days) / unitsPrevious7Days) * 100.0;
    } else if (unitsLast7Days > 0) {
      trendPercent = 100.0; // New or sudden surge
    }

    final locExp = AssistantStrings.demandForecast(
      product.name,
      forecastUnits,
      product.unit,
      trendPercent.round(),
    );

    return ForecastResult(
      productId: product.id,
      productName: product.name,
      averageDailySales: avgDaily,
      forecastUnitsNext7Days: forecastUnits,
      trendPercent: trendPercent,
      explanation: locExp.en,
      localizedExplanation: locExp,
    );
  }

  /// Returns best sellers ranked by units or revenue for a given date window.
  List<BestSellerItem> bestSellers(
    List<Product> products,
    List<SaleItem> saleItems,
    List<Sale> sales, {
    DateTime? startDate,
    DateTime? endDate,
    int limit = 5,
    bool byRevenue = false,
  }) {
    if (products.isEmpty || saleItems.isEmpty) return [];

    final salesMap = {for (final s in sales) s.id: s.createdAt};
    final productMap = {for (final p in products) p.id: p};

    final unitsMap = <int, double>{};
    final revenueMap = <int, double>{};

    for (final item in saleItems) {
      final createdAt = salesMap[item.saleId];
      if (createdAt != null) {
        if (startDate != null && createdAt.isBefore(startDate)) continue;
        if (endDate != null && createdAt.isAfter(endDate)) continue;
      }

      unitsMap[item.productId] = (unitsMap[item.productId] ?? 0.0) + item.quantity;
      revenueMap[item.productId] = (revenueMap[item.productId] ?? 0.0) + (item.quantity * item.unitPrice);
    }

    final items = <BestSellerItem>[];
    for (final entry in unitsMap.entries) {
      final product = productMap[entry.key];
      if (product == null) continue;
      items.add(BestSellerItem(
        product: product,
        unitsSold: entry.value,
        revenue: revenueMap[entry.key] ?? 0.0,
      ));
    }

    if (byRevenue) {
      items.sort((a, b) => b.revenue.compareTo(a.revenue));
    } else {
      items.sort((a, b) => b.unitsSold.compareTo(a.unitsSold));
    }

    return items.take(limit).toList();
  }

  /// Identifies slow movers: products with weekly sales (last 7 days) below 10%
  /// of current stock, and stock above its safety stock.
  List<SlowMoverItem> slowMovers(
    List<Product> products,
    List<SaleItem> saleItems,
    List<Sale> sales,
    DateTime now,
  ) {
    if (products.isEmpty) return [];

    final cutoff7Days = now.subtract(const Duration(days: 7));
    final salesMap = {for (final s in sales) s.id: s.createdAt};

    // Calculate last 7 days units sold per product
    final weeklyUnits = <int, double>{};
    for (final item in saleItems) {
      final createdAt = salesMap[item.saleId];
      if (createdAt != null && createdAt.isAfter(cutoff7Days) && !createdAt.isAfter(now)) {
        weeklyUnits[item.productId] = (weeklyUnits[item.productId] ?? 0.0) + item.quantity;
      }
    }

    final results = <SlowMoverItem>[];
    for (final product in products) {
      // Must have stock above safety stock
      if (product.stock <= product.safetyStock) continue;

      final sold = weeklyUnits[product.id] ?? 0.0;
      final stockThreshold = product.stock * 0.10;

      if (sold < stockThreshold) {
        final percentage = product.stock > 0 ? (sold / product.stock) * 100.0 : 0.0;
        final locExp = LocalizedText(
          en: '${product.name}: Stock ${product.stock} ${product.unit}, but only ${sold.toStringAsFixed(1)} sold this week (${percentage.toStringAsFixed(1)}%). Slow moving.',
          ta: '${product.name}: ஸ்டாக் ${product.stock} ${product.unit}, ஆனால் இந்த வாரம் ${sold.toStringAsFixed(1)} மட்டுமே விற்பனையானது (${percentage.toStringAsFixed(1)}%). மெதுவாக நகர்கிறது.',
        );

        results.add(SlowMoverItem(
          product: product,
          weeklySales: sold,
          currentStock: product.stock,
          salesPercentageOfStock: percentage,
          explanation: locExp.en,
          localizedExplanation: locExp,
        ));
      }
    }

    // Sort by lowest sales percentage first (slowest first)
    results.sort((a, b) => a.salesPercentageOfStock.compareTo(b.salesPercentageOfStock));
    return results;
  }

  /// Compares sales periods: today vs yesterday, this week vs last week, this month vs last month.
  PeriodComparisons salesComparison(List<Sale> sales, DateTime now) {
    // 1. Today vs Yesterday (Calendar day)
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));
    final yesterdayEnd = todayStart;

    double todaySales = 0.0;
    double yesterdaySales = 0.0;

    // 2. This week (last 7 days) vs Last week (previous 7 days)
    final weekStart = now.subtract(const Duration(days: 7));
    final prevWeekStart = now.subtract(const Duration(days: 14));
    double thisWeekSales = 0.0;
    double lastWeekSales = 0.0;

    // 3. This month vs Last month
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final nextMonthStart = DateTime(now.year, now.month + 1, 1);
    final lastMonthStart = DateTime(now.year, now.month - 1, 1);
    double thisMonthSales = 0.0;
    double lastMonthSales = 0.0;

    for (final s in sales) {
      final t = s.createdAt;
      final amt = s.totalAmount;

      // Day
      if (!t.isBefore(todayStart) && t.isBefore(todayEnd)) {
        todaySales += amt;
      } else if (!t.isBefore(yesterdayStart) && t.isBefore(yesterdayEnd)) {
        yesterdaySales += amt;
      }

      // Week
      if (t.isAfter(weekStart) && !t.isAfter(now)) {
        thisWeekSales += amt;
      } else if (t.isAfter(prevWeekStart) && !t.isAfter(weekStart)) {
        lastWeekSales += amt;
      }

      // Month
      if (!t.isBefore(thisMonthStart) && t.isBefore(nextMonthStart)) {
        thisMonthSales += amt;
      } else if (!t.isBefore(lastMonthStart) && t.isBefore(thisMonthStart)) {
        lastMonthSales += amt;
      }
    }

    return PeriodComparisons(
      todayVsYesterday: _buildComparison(
        todaySales,
        yesterdaySales,
        periodNameEn: "Today's",
        prevPeriodNameEn: 'yesterday',
        periodNameTa: 'இன்றைய',
        prevPeriodNameTa: 'நேற்றை',
      ),
      thisWeekVsLastWeek: _buildComparison(
        thisWeekSales,
        lastWeekSales,
        periodNameEn: "This week's",
        prevPeriodNameEn: 'last week',
        periodNameTa: 'இந்த வார',
        prevPeriodNameTa: 'கடந்த வாரத்தை',
      ),
      thisMonthVsLastMonth: _buildComparison(
        thisMonthSales,
        lastMonthSales,
        periodNameEn: "This month's",
        prevPeriodNameEn: 'last month',
        periodNameTa: 'இந்த மாத',
        prevPeriodNameTa: 'கடந்த மாதத்தை',
      ),
    );
  }

  SalesComparisonResult _buildComparison(
    double current,
    double previous, {
    required String periodNameEn,
    required String prevPeriodNameEn,
    required String periodNameTa,
    required String prevPeriodNameTa,
  }) {
    final diff = current - previous;
    final isUp = diff > 0.001;
    final isDown = diff < -0.001;
    final isNeutral = !isUp && !isDown;

    double pct = 0.0;
    if (previous > 0) {
      pct = ((current - previous) / previous) * 100.0;
    } else if (current > 0) {
      pct = 100.0;
    }

    final intCurrent = current.round();
    final intDiff = diff.abs().round();
    final intPct = pct.abs().round();

    LocalizedText localizedExplanation;
    if (isNeutral) {
      localizedExplanation = AssistantStrings.salesComparisonNeutral(
        periodNameEn,
        intCurrent,
        prevPeriodNameEn,
      );
    } else if (isUp) {
      localizedExplanation = AssistantStrings.salesComparisonUp(
        periodNameEn,
        intCurrent,
        prevPeriodNameEn,
        intDiff,
        intPct,
      );
    } else {
      localizedExplanation = AssistantStrings.salesComparisonDown(
        periodNameEn,
        intCurrent,
        prevPeriodNameEn,
        intDiff,
        intPct,
      );
    }

    return SalesComparisonResult(
      currentAmount: current,
      previousAmount: previous,
      difference: diff,
      percentChange: pct,
      isUp: isUp,
      isNeutral: isNeutral,
      explanation: localizedExplanation.en,
      localizedExplanation: localizedExplanation,
    );
  }

  /// Calculates complete monthly financial & operational report.
  MonthlyReportResult monthlyReport(
    List<Product> products,
    List<SaleItem> saleItems,
    List<Sale> sales,
    List<Expense> expenses, {
    required int year,
    required int month,
  }) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);

    // Sales in month
    final monthSales = sales.where((s) => !s.createdAt.isBefore(start) && s.createdAt.isBefore(end)).toList();
    final monthSaleIds = {for (final s in monthSales) s.id};
    final revenue = monthSales.fold<double>(0.0, (sum, s) => sum + s.totalAmount);

    // COGS
    double cogs = 0.0;
    final monthSaleItems = <SaleItem>[];
    for (final item in saleItems) {
      if (monthSaleIds.contains(item.saleId)) {
        monthSaleItems.add(item);
        cogs += item.quantity * item.unitCost;
      }
    }

    // Expenses in month
    final monthExpenses = expenses.where((e) => !e.date.isBefore(start) && e.date.isBefore(end)).toList();
    final expensesTotal = monthExpenses.fold<double>(0.0, (sum, e) => sum + e.amount);

    final estimatedProfit = revenue - cogs - expensesTotal;

    // Top 5 products
    final topProducts = bestSellers(
      products,
      monthSaleItems,
      monthSales,
      startDate: start,
      endDate: end,
      limit: 5,
    );

    final monthNameEn = _monthName(month);
    final monthNameTa = AppDateFormatter.monthName(month, AppLanguage.tamil);
    final locExp = LocalizedText(
      en: '$monthNameEn $year Report: Revenue ${CurrencyFormatter.format(revenue)}, '
          'COGS ${CurrencyFormatter.format(cogs)}, Expenses ${CurrencyFormatter.format(expensesTotal)}. '
          'Estimated Profit: ${CurrencyFormatter.format(estimatedProfit)}.',
      ta: '$monthNameTa $year அறிக்கை: வருமானம் ${CurrencyFormatter.format(revenue)}, '
          'கொள்முதல் செலவு ${CurrencyFormatter.format(cogs)}, செலவுகள் ${CurrencyFormatter.format(expensesTotal)}. '
          'உத்தேச லாபம்: ${CurrencyFormatter.format(estimatedProfit)}.',
    );

    final breakdown = expenseSummary(monthExpenses);

    return MonthlyReportResult(
      year: year,
      month: month,
      revenue: revenue,
      cogs: cogs,
      expensesTotal: expensesTotal,
      estimatedProfit: estimatedProfit,
      topProducts: topProducts,
      explanation: locExp.en,
      localizedExplanation: locExp,
      expenseBreakdown: breakdown,
    );
  }

  /// Calculates single day report with profit, sold products, and alerts.
  DailyReportResult dailyReport(
    List<Product> products,
    List<SaleItem> saleItems,
    List<Sale> sales,
    List<Expense> expenses,
    DateTime now, {
    DateTime? date,
  }) {
    final targetDate = date ?? now;
    final dayStart = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    final daySales = sales.where((s) => !s.createdAt.isBefore(dayStart) && s.createdAt.isBefore(dayEnd)).toList();
    final daySaleIds = {for (final s in daySales) s.id};
    final revenue = daySales.fold<double>(0.0, (sum, s) => sum + s.totalAmount);

    // COGS and quantities
    double cogs = 0.0;
    final qtyMap = <int, double>{};
    final revMap = <int, double>{};

    for (final item in saleItems) {
      if (daySaleIds.contains(item.saleId)) {
        cogs += item.quantity * item.unitCost;
        qtyMap[item.productId] = (qtyMap[item.productId] ?? 0.0) + item.quantity;
        revMap[item.productId] = (revMap[item.productId] ?? 0.0) + (item.quantity * item.unitPrice);
      }
    }

    final productMap = {for (final p in products) p.id: p};
    final productsSold = <ProductQuantitySold>[];
    for (final entry in qtyMap.entries) {
      final product = productMap[entry.key];
      if (product == null) continue;
      productsSold.add(ProductQuantitySold(
        productId: product.id,
        productName: product.name,
        quantitySold: entry.value,
        unit: product.unit,
        revenue: revMap[entry.key] ?? 0.0,
      ));
    }
    productsSold.sort((a, b) => b.revenue.compareTo(a.revenue));

    // Daily expense share: average of expenses over last 30 days
    final cutoff30 = dayStart.subtract(const Duration(days: 30));
    final recentExpenses = expenses.where((e) => !e.date.isBefore(cutoff30) && e.date.isBefore(dayEnd)).toList();
    final totalExpenseWindow = recentExpenses.fold<double>(0.0, (sum, e) => sum + e.amount);
    final expenseShare = recentExpenses.isNotEmpty ? totalExpenseWindow / 30.0 : 0.0;

    final estimatedProfit = revenue - cogs - expenseShare;

    // Alerts
    final lowStockAlerts = products.where((p) => p.stock <= p.safetyStock).toList();
    final expiringAlerts = products.where((p) {
      if (p.expiryDate == null) return false;
      final diff = p.expiryDate!.difference(dayStart).inDays;
      return diff >= 0 && diff <= 10;
    }).toList();

    final locExp = LocalizedText(
      en: 'Sales: ${CurrencyFormatter.format(revenue)}, '
          'Profit: ${CurrencyFormatter.format(estimatedProfit)}. '
          '${lowStockAlerts.length} products low on stock, ${expiringAlerts.length} expiring soon.',
      ta: 'விற்பனை: ${CurrencyFormatter.format(revenue)}, '
          'லாபம்: ${CurrencyFormatter.format(estimatedProfit)}. '
          '${lowStockAlerts.length} பொருட்கள் குறைந்த ஸ்டாக்கில் உள்ளன, ${expiringAlerts.length} விரைவில் காலாவதி.',
    );

    return DailyReportResult(
      date: dayStart,
      revenue: revenue,
      cogs: cogs,
      expenseShare: expenseShare,
      estimatedProfit: estimatedProfit,
      productsSold: productsSold,
      lowStockAlerts: lowStockAlerts,
      expiringAlerts: expiringAlerts,
      explanation: locExp.en,
      localizedExplanation: locExp,
      billsCount: daySales.length,
    );
  }

  /// Categorizes expenses and computes breakdown percentages.
  List<ExpenseCategorySummary> expenseSummary(
    List<Expense> expenses, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final catMap = <String, double>{};
    double total = 0.0;

    for (final e in expenses) {
      if (startDate != null && e.date.isBefore(startDate)) continue;
      if (endDate != null && e.date.isAfter(endDate)) continue;

      catMap[e.category] = (catMap[e.category] ?? 0.0) + e.amount;
      total += e.amount;
    }

    final list = <ExpenseCategorySummary>[];
    for (final entry in catMap.entries) {
      final pct = total > 0 ? (entry.value / total) * 100.0 : 0.0;
      list.add(ExpenseCategorySummary(
        category: entry.key,
        amount: entry.value,
        percentOfTotal: pct,
      ));
    }

    list.sort((a, b) => b.amount.compareTo(a.amount));
    return list;
  }

  /// Identifies top growing products ranked by forecast demand and positive trend
  /// ("endha product future-la adhigama sell aagum").
  List<GrowthProduct> topGrowthProducts(
    List<Product> products,
    List<SaleItem> saleItems,
    List<Sale> sales,
    DateTime now, {
    int limit = 5,
  }) {
    if (products.isEmpty) return [];

    final cutoff7Days = now.subtract(const Duration(days: 7));
    final cutoff14Days = now.subtract(const Duration(days: 14));
    final salesMap = {for (final s in sales) s.id: s.createdAt};

    final currentUnits = <int, double>{};
    final prevUnits = <int, double>{};

    for (final item in saleItems) {
      final createdAt = salesMap[item.saleId];
      if (createdAt == null) continue;

      if (createdAt.isAfter(cutoff7Days) && !createdAt.isAfter(now)) {
        currentUnits[item.productId] = (currentUnits[item.productId] ?? 0.0) + item.quantity;
      } else if (createdAt.isAfter(cutoff14Days) && !createdAt.isAfter(cutoff7Days)) {
        prevUnits[item.productId] = (prevUnits[item.productId] ?? 0.0) + item.quantity;
      }
    }

    final growthList = <GrowthProduct>[];
    for (final product in products) {
      final cUnits = currentUnits[product.id] ?? 0.0;
      final pUnits = prevUnits[product.id] ?? 0.0;

      // Must have some current sales
      if (cUnits <= 0) continue;

      double trend = 0.0;
      if (pUnits > 0) {
        trend = ((cUnits - pUnits) / pUnits) * 100.0;
      } else {
        trend = 100.0; // New product surging
      }

      // Only include products with positive growth trend
      if (trend <= 0) continue;

      final avgDaily = cUnits / 7.0;
      final forecast = (avgDaily * 7.0).ceil();
      final trendSign = trend >= 0 ? '+' : '';

      final locExp = LocalizedText(
        en: 'Demand surging for ${product.name}! Demand trend: $trendSign${trend.toStringAsFixed(1)}%, next week forecast: $forecast ${product.unit}.',
        ta: '${product.name} தேவை வேகமாக அதிகரிக்கிறது! தேவை போக்கு: $trendSign${trend.toStringAsFixed(1)}%, அடுத்த வார தேவை: $forecast ${product.unit}.',
      );

      growthList.add(GrowthProduct(
        product: product,
        current7DaysUnits: cUnits,
        previous7DaysUnits: pUnits,
        trendPercent: trend,
        forecastNext7Days: forecast,
        explanation: locExp.en,
        localizedExplanation: locExp,
      ));
    }

    // Sort by forecast demand and positive trend percent
    growthList.sort((a, b) {
      final trendCmp = b.trendPercent.compareTo(a.trendPercent);
      if (trendCmp != 0) return trendCmp;
      return b.forecastNext7Days.compareTo(a.forecastNext7Days);
    });

    return growthList.take(limit).toList();
  }

  /// Calculates 7-day daily sales trend points ending with [now], with weekday labels.
  SevenDaySalesTrend sevenDaySalesTrend(List<Sale> sales, DateTime now) {
    final points = <DailySalesPoint>[];
    final salesMap = <DateTime, double>{};

    for (final s in sales) {
      final day = DateTime(s.createdAt.year, s.createdAt.month, s.createdAt.day);
      salesMap[day] = (salesMap[day] ?? 0.0) + s.totalAmount;
    }

    const weekdayNames = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final today = DateTime(now.year, now.month, now.day);
    double total = 0.0;
    DailySalesPoint? highest;

    for (int i = 6; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final dayTotal = salesMap[d] ?? 0.0;
      total += dayTotal;
      final point = DailySalesPoint(
        date: d,
        dayLabel: weekdayNames[d.weekday],
        totalSales: dayTotal,
        isToday: i == 0,
      );
      points.add(point);
      if (highest == null || dayTotal > highest.totalSales) {
        highest = point;
      }
    }

    final avgDaily = total / 7.0;
    final highestStrEn = highest != null && highest.totalSales > 0
        ? 'Highest on ${highest.dayLabel}: ₹${CurrencyFormatter.format(highest.totalSales)}.'
        : '';
    final highestStrTa = highest != null && highest.totalSales > 0
        ? 'அதிகபட்ச விற்பனை நாள்: ${highest.dayLabel} (₹${CurrencyFormatter.format(highest.totalSales)}).'
        : '';
    final locExp = LocalizedText(
      en: '7-day sales trend: Total ₹${CurrencyFormatter.format(total)}, '
          'daily average ₹${CurrencyFormatter.format(avgDaily)}. $highestStrEn',
      ta: '7 நாள் விற்பனை போக்கு: மொத்தம் ₹${CurrencyFormatter.format(total)}, '
          'தினசரி சராசரி ₹${CurrencyFormatter.format(avgDaily)}. $highestStrTa',
    );

    return SevenDaySalesTrend(
      points: points,
      totalSales: total,
      averageDailySales: avgDaily,
      highestDay: highest,
      explanation: locExp.en,
      localizedExplanation: locExp,
    );
  }

  /// Forecasts next-week demand for all products, sorted by forecast units descending.
  List<ProductDemandForecast> demandForecasts(
    List<Product> products,
    List<SaleItem> saleItems,
    List<Sale> sales,
    DateTime now, {
    int limit = 6,
  }) {
    if (products.isEmpty) return [];

    final results = <ProductDemandForecast>[];
    for (final p in products) {
      final fc = forecastNext7Days(p, saleItems, sales, now);
      final daysOfStock = fc.averageDailySales > 0
          ? (p.stock / fc.averageDailySales)
          : (p.stock > 0 ? 999.0 : 0.0);
      final isRising = fc.trendPercent > 30.0;

      results.add(ProductDemandForecast(
        product: p,
        forecastUnits: fc.forecastUnitsNext7Days,
        averageDailySales: fc.averageDailySales,
        trendPercent: fc.trendPercent,
        daysOfStockLeft: daysOfStock,
        isRising: isRising,
        explanation: fc.localizedExplanation?.en ?? fc.explanation,
        localizedExplanation: fc.localizedExplanation,
      ));
    }

    results.sort((a, b) => b.forecastUnits.compareTo(a.forecastUnits));
    return results.take(limit).toList();
  }

  /// Speech-friendly explanation for best sellers.
  LocalizedText localizedBestSellersExplanation(List<BestSellerItem> items, {bool byRevenue = false, int days = 7}) {
    if (items.isEmpty) {
      return LocalizedText(
        en: 'No sales recorded in the last $days days.',
        ta: 'கடந்த $days நாட்களில் விற்பனை எதுவும் பதிவாகவில்லை.',
      );
    }
    final top = items.first;
    final periodTextEn = days == 30 ? 'in the last 30 days' : 'this week';
    final periodTextTa = days == 30 ? 'கடந்த 30 நாட்களில்' : 'இந்த வாரம்';
    if (byRevenue) {
      return LocalizedText(
        en: 'Best seller by collection $periodTextEn: ${top.product.name}, total collection ₹${CurrencyFormatter.format(top.revenue)}.',
        ta: '$periodTextTa அதிக வருமானம் தந்த பொருள்: ${top.product.name}, மொத்த வசூல் ₹${CurrencyFormatter.format(top.revenue)}.',
      );
    } else {
      return LocalizedText(
        en: 'Top selling product $periodTextEn: ${top.product.name}, ${top.unitsSold.toInt()} ${top.product.unit} sold.',
        ta: '$periodTextTa அதிகம் விற்பனையான பொருள்: ${top.product.name}, ${top.unitsSold.toInt()} ${top.product.unit} விற்பனையானது.',
      );
    }
  }

  String bestSellersExplanation(List<BestSellerItem> items, {bool byRevenue = false, int days = 7}) {
    return localizedBestSellersExplanation(items, byRevenue: byRevenue, days: days).en;
  }

  /// Speech-friendly explanation for slow movers.
  LocalizedText localizedSlowMoversSectionExplanation(DiscountAnalysisSummary summary) {
    if (summary.items.isEmpty) {
      return const LocalizedText(
        en: 'All products are moving well. No slow movers.',
        ta: 'எல்லா பொருட்களும் நன்றாக விற்கின்றன. மெதுவாக நகரும் பொருட்கள் எதுவும் இல்லை.',
      );
    }
    final count = summary.items.length;
    final locked = CurrencyFormatter.format(summary.totalValueLocked);
    return LocalizedText(
      en: '$count products are slow moving. Total locked capital ₹$locked. Check discount suggestions.',
      ta: '$count பொருட்கள் மெதுவாக நகர்கின்றன. முடங்கியுள்ள மொத்த தொகை ₹$locked. தள்ளுபடி பரிந்துரைகளை பார்க்கவும்.',
    );
  }

  String slowMoversSectionExplanation(DiscountAnalysisSummary summary) {
    return localizedSlowMoversSectionExplanation(summary).en;
  }

  static String _monthName(int month) {
    const months = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    if (month >= 1 && month <= 12) return months[month];
    return 'Month $month';
  }
}
