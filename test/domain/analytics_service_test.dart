import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/domain/services/analytics_service.dart';

void main() {
  const service = AnalyticsService();
  final now = DateTime(2026, 11, 27, 12, 0, 0);

  // Helper products
  final productSugar = Product(
    id: 1,
    name: 'White Refined Sugar',
    aliases: 'sugar,sakkarai',
    unit: 'kg',
    sellingPrice: 46.0,
    costPrice: 40.0,
    stock: 85.0,
    safetyStock: 25.0,
    supplierDeliveryDays: 1,
    category: 'Staples',
  );

  final productRice = Product(
    id: 2,
    name: 'Ponni Boiled Rice',
    aliases: 'rice,arisi',
    unit: 'kg',
    sellingPrice: 60.0,
    costPrice: 50.0,
    stock: 140.0,
    safetyStock: 40.0,
    supplierDeliveryDays: 2,
    category: 'Staples',
  );

  final productSlow = Product(
    id: 3,
    name: 'Luxury Saffron',
    aliases: 'saffron,kungumapoo',
    unit: 'piece',
    sellingPrice: 400.0,
    costPrice: 320.0,
    stock: 50.0,
    safetyStock: 10.0,
    supplierDeliveryDays: 3,
    category: 'Spices',
  );

  final productOil = Product(
    id: 4,
    name: 'Sunflower Oil',
    aliases: 'oil,ennai',
    unit: 'litre',
    sellingPrice: 150.0,
    costPrice: 120.0,
    stock: 100.0,
    safetyStock: 20.0,
    supplierDeliveryDays: 2,
    category: 'Oils',
  );

  final productNew3Days = Product(
    id: 5,
    name: 'Organic Honey',
    aliases: 'honey,then',
    unit: 'piece',
    sellingPrice: 200.0,
    costPrice: 150.0,
    stock: 30.0,
    safetyStock: 5.0,
    supplierDeliveryDays: 2,
    category: 'Staples',
  );

  final productZeroSales = Product(
    id: 6,
    name: 'Rare Item',
    aliases: 'rare',
    unit: 'piece',
    sellingPrice: 500.0,
    costPrice: 400.0,
    stock: 20.0,
    safetyStock: 5.0,
    supplierDeliveryDays: 3,
    category: 'Gourmet',
  );

  group('AnalyticsService - averageDailySales & forecastNext7Days', () {
    test('averageDailySales divides last 7 days units by 7', () {
      final sales = [
        Sale(id: 1, createdAt: now.subtract(const Duration(days: 1)), totalAmount: 460.0, source: 'manual'),
        Sale(id: 2, createdAt: now.subtract(const Duration(days: 3)), totalAmount: 460.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 1, quantity: 10.0, unitPrice: 46.0, unitCost: 40.0),
        SaleItem(id: 2, saleId: 2, productId: 1, quantity: 11.0, unitPrice: 46.0, unitCost: 40.0),
      ];

      final avg = service.averageDailySales(1, items, sales, now);
      // (10 + 11) / 7 = 21 / 7 = 3.0
      expect(avg, equals(3.0));
    });

    test('handles product with only 3 days of history safely', () {
      // Sold 6 units 2 days ago
      final sales = [
        Sale(id: 1, createdAt: now.subtract(const Duration(days: 2)), totalAmount: 1200.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 5, quantity: 6.0, unitPrice: 200.0, unitCost: 150.0),
      ];

      final avg = service.averageDailySales(5, items, sales, now);
      // 6 / 7 = ~0.857
      expect(avg, closeTo(0.857, 0.001));

      final forecast = service.forecastNext7Days(productNew3Days, items, sales, now);
      expect(forecast.forecastUnitsNext7Days, equals(6));
      expect(forecast.trendPercent, equals(100.0)); // First week
      expect(forecast.explanation, contains('Organic Honey'));
    });

    test('handles zero sales safely without divide-by-zero', () {
      final avg = service.averageDailySales(6, [], [], now);
      expect(avg, equals(0.0));

      final forecast = service.forecastNext7Days(productZeroSales, [], [], now);
      expect(forecast.averageDailySales, equals(0.0));
      expect(forecast.forecastUnitsNext7Days, equals(0));
      expect(forecast.trendPercent, equals(0.0));
    });

    test('forecastNext7Days computes correct trend comparing last 7 days vs previous 7 days', () {
      // Previous 7 days (day 10 ago): 10 units
      // Last 7 days (day 2 ago): 25 units
      final sales = [
        Sale(id: 1, createdAt: now.subtract(const Duration(days: 10)), totalAmount: 1500.0, source: 'manual'),
        Sale(id: 2, createdAt: now.subtract(const Duration(days: 2)), totalAmount: 3750.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 4, quantity: 10.0, unitPrice: 150.0, unitCost: 120.0),
        SaleItem(id: 2, saleId: 2, productId: 4, quantity: 25.0, unitPrice: 150.0, unitCost: 120.0),
      ];

      final forecast = service.forecastNext7Days(productOil, items, sales, now);
      // (25 - 10) / 10 = +150% trend
      expect(forecast.trendPercent, equals(150.0));
      // 25 / 7 = 3.5714 => ceil = 25 units
      expect(forecast.forecastUnitsNext7Days, equals(25));
      expect(forecast.explanation, contains('+150.0% adhigam'));
    });
  });

  group('AnalyticsService - slowMovers & bestSellers', () {
    test('slowMovers detects product with weekly sales < 10% of stock and stock > safetyStock', () {
      // Luxury Saffron: stock 50, safety 10. 10% of stock is 5. Sold only 2 units.
      final sales = [
        Sale(id: 1, createdAt: now.subtract(const Duration(days: 3)), totalAmount: 800.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 3, quantity: 2.0, unitPrice: 400.0, unitCost: 320.0),
        SaleItem(id: 2, saleId: 1, productId: 1, quantity: 20.0, unitPrice: 46.0, unitCost: 40.0),
      ];

      final slow = service.slowMovers([productSugar, productSlow], items, sales, now);
      expect(slow.length, equals(1));
      expect(slow.first.product.name, equals('Luxury Saffron'));
      expect(slow.first.weeklySales, equals(2.0));
      expect(slow.first.salesPercentageOfStock, equals(4.0)); // 2 / 50 * 100 = 4%
      expect(slow.first.explanation, contains('Very slow'));
    });

    test('slowMovers ignores products with stock <= safetyStock', () {
      final lowStockProduct = Product(
        id: 7,
        name: 'Low Stock Item',
        aliases: 'low',
        unit: 'piece',
        sellingPrice: 100.0,
        costPrice: 80.0,
        stock: 5.0,
        safetyStock: 10.0, // stock <= safetyStock
        supplierDeliveryDays: 2,
        category: 'Test',
      );

      final slow = service.slowMovers([lowStockProduct], [], [], now);
      expect(slow, isEmpty);
    });

    test('bestSellers ranks correctly by units and by revenue', () {
      final sales = [
        Sale(id: 1, createdAt: now.subtract(const Duration(days: 1)), totalAmount: 1000.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 1, quantity: 20.0, unitPrice: 46.0, unitCost: 40.0), // Rev: 920
        SaleItem(id: 2, saleId: 1, productId: 2, quantity: 10.0, unitPrice: 60.0, unitCost: 50.0), // Rev: 600
        SaleItem(id: 3, saleId: 1, productId: 3, quantity: 3.0, unitPrice: 400.0, unitCost: 320.0), // Rev: 1200
      ];

      final byUnits = service.bestSellers([productSugar, productRice, productSlow], items, sales);
      expect(byUnits.first.product.name, equals('White Refined Sugar')); // 20 units

      final byRev = service.bestSellers([productSugar, productRice, productSlow], items, sales, byRevenue: true);
      expect(byRev.first.product.name, equals('Luxury Saffron')); // ₹1200 revenue
    });
  });

  group('AnalyticsService - Period Comparisons & Month Boundaries', () {
    test('salesComparison handles today vs yesterday, week vs week, month vs month', () {
      final sales = [
        // Today
        Sale(id: 1, createdAt: now.subtract(const Duration(hours: 2)), totalAmount: 3000.0, source: 'manual'),
        // Yesterday
        Sale(id: 2, createdAt: now.subtract(const Duration(days: 1, hours: 2)), totalAmount: 2000.0, source: 'manual'),
        // Last week (day 10)
        Sale(id: 3, createdAt: now.subtract(const Duration(days: 10)), totalAmount: 1500.0, source: 'manual'),
      ];

      final comp = service.salesComparison(sales, now);
      // Today (3000) vs Yesterday (2000) => +1000 (+50%)
      expect(comp.todayVsYesterday.currentAmount, equals(3000.0));
      expect(comp.todayVsYesterday.previousAmount, equals(2000.0));
      expect(comp.todayVsYesterday.difference, equals(1000.0));
      expect(comp.todayVsYesterday.percentChange, equals(50.0));
      expect(comp.todayVsYesterday.isUp, isTrue);
      expect(comp.todayVsYesterday.explanation, contains('adhigam'));
    });

    test('salesComparison handles month boundary across January and December correctly', () {
      final janDate = DateTime(2026, 1, 15, 10, 0, 0);
      final sales = [
        // January 2026
        Sale(id: 1, createdAt: DateTime(2026, 1, 5), totalAmount: 5000.0, source: 'manual'),
        // December 2025
        Sale(id: 2, createdAt: DateTime(2025, 12, 20), totalAmount: 4000.0, source: 'manual'),
      ];

      final comp = service.salesComparison(sales, janDate);
      expect(comp.thisMonthVsLastMonth.currentAmount, equals(5000.0));
      expect(comp.thisMonthVsLastMonth.previousAmount, equals(4000.0));
      expect(comp.thisMonthVsLastMonth.percentChange, equals(25.0));
    });
  });

  group('AnalyticsService - monthlyReport, dailyReport & growthProducts', () {
    test('monthlyReport calculates revenue, cogs, expenses and profit correctly', () {
      final sales = [
        Sale(id: 1, createdAt: DateTime(2026, 11, 10), totalAmount: 1000.0, source: 'manual'),
        Sale(id: 2, createdAt: DateTime(2026, 11, 20), totalAmount: 2000.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 1, quantity: 20.0, unitPrice: 50.0, unitCost: 40.0), // cogs: 800
        SaleItem(id: 2, saleId: 2, productId: 2, quantity: 25.0, unitPrice: 80.0, unitCost: 60.0), // cogs: 1500
      ];
      final expenses = [
        Expense(id: 1, date: DateTime(2026, 11, 1), category: 'Rent', amount: 500.0, note: 'Shop rent'),
      ];

      final report = service.monthlyReport(
        [productSugar, productRice],
        items,
        sales,
        expenses,
        year: 2026,
        month: 11,
      );

      // Revenue: 3000, COGS: 2300, Expenses: 500, Profit: 3000 - 2300 - 500 = 200
      expect(report.revenue, equals(3000.0));
      expect(report.cogs, equals(2300.0));
      expect(report.expensesTotal, equals(500.0));
      expect(report.estimatedProfit, equals(200.0));
      expect(report.explanation, contains('November 2026'));
      expect(report.explanation, contains('Laabam'));
      expect(report.expenseBreakdown.length, equals(1));
      expect(report.expenseBreakdown.first.category, equals('Rent'));
    });

    test('dailyReport includes products sold, expense share and low stock count', () {
      final today = DateTime(2026, 11, 27);
      final sales = [
        Sale(id: 1, createdAt: DateTime(2026, 11, 27, 10, 0), totalAmount: 460.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 1, quantity: 10.0, unitPrice: 46.0, unitCost: 40.0),
      ];
      final expenses = [
        Expense(id: 1, date: DateTime(2026, 11, 20), category: 'Electricity', amount: 300.0, note: 'EB'),
      ];

      final report = service.dailyReport(
        [productSugar],
        items,
        sales,
        expenses,
        now,
        date: today,
      );

      expect(report.revenue, equals(460.0));
      expect(report.cogs, equals(400.0));
      expect(report.expenseShare, equals(10.0)); // 300 / 30 = 10
      expect(report.estimatedProfit, equals(50.0)); // 460 - 400 - 10 = 50
      expect(report.productsSold.length, equals(1));
      expect(report.productsSold.first.quantitySold, equals(10.0));
      expect(report.billsCount, equals(1));
    });

    test('topGrowthProducts ranks products by forecast and positive trend', () {
      final sales = [
        // Oil: 10 units prev week, 30 units this week (+200%)
        Sale(id: 1, createdAt: now.subtract(const Duration(days: 10)), totalAmount: 1500.0, source: 'manual'),
        Sale(id: 2, createdAt: now.subtract(const Duration(days: 2)), totalAmount: 4500.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 4, quantity: 10.0, unitPrice: 150.0, unitCost: 120.0),
        SaleItem(id: 2, saleId: 2, productId: 4, quantity: 30.0, unitPrice: 150.0, unitCost: 120.0),
      ];

      final growth = service.topGrowthProducts([productOil, productSugar], items, sales, now);
      expect(growth.length, equals(1));
      expect(growth.first.product.name, equals('Sunflower Oil'));
      expect(growth.first.trendPercent, equals(200.0));
      expect(growth.first.forecastNext7Days, equals(30));
      expect(growth.first.explanation, contains('future-la adhigama sell aagum'));
    });

    test('sevenDaySalesTrend computes 7 points with weekday labels and highlight for today', () {
      final sales = [
        Sale(id: 1, createdAt: now.subtract(const Duration(days: 6)), totalAmount: 500.0, source: 'manual'),
        Sale(id: 2, createdAt: now.subtract(const Duration(days: 1)), totalAmount: 1200.0, source: 'manual'),
        Sale(id: 3, createdAt: now, totalAmount: 1500.0, source: 'manual'),
      ];

      final trend = service.sevenDaySalesTrend(sales, now);
      expect(trend.points.length, equals(7));
      expect(trend.totalSales, equals(3200.0));
      expect(trend.points.last.isToday, isTrue);
      expect(trend.points.last.totalSales, equals(1500.0));
      expect(trend.highestDay?.totalSales, equals(1500.0));
      expect(trend.explanation, contains('7-day sales trend'));
    });

    test('demandForecasts generates next-week forecast and marks rising products (>30%)', () {
      final sales = [
        // Oil surged: 10 units prev week, 30 units this week (+200% > 30%)
        Sale(id: 1, createdAt: now.subtract(const Duration(days: 10)), totalAmount: 1500.0, source: 'manual'),
        Sale(id: 2, createdAt: now.subtract(const Duration(days: 2)), totalAmount: 4500.0, source: 'manual'),
        // Sugar stable: 10 units prev week, 10 units this week
        Sale(id: 3, createdAt: now.subtract(const Duration(days: 10)), totalAmount: 460.0, source: 'manual'),
        Sale(id: 4, createdAt: now.subtract(const Duration(days: 2)), totalAmount: 460.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 4, quantity: 10.0, unitPrice: 150.0, unitCost: 120.0),
        SaleItem(id: 2, saleId: 2, productId: 4, quantity: 30.0, unitPrice: 150.0, unitCost: 120.0),
        SaleItem(id: 3, saleId: 3, productId: 1, quantity: 10.0, unitPrice: 46.0, unitCost: 40.0),
        SaleItem(id: 4, saleId: 4, productId: 1, quantity: 10.0, unitPrice: 46.0, unitCost: 40.0),
      ];

      final forecasts = service.demandForecasts([productOil, productSugar], items, sales, now);
      expect(forecasts.length, equals(2));
      final oilForecast = forecasts.firstWhere((f) => f.product.id == 4);
      expect(oilForecast.isRising, isTrue);
      expect(oilForecast.trendPercent, equals(200.0));
      expect(oilForecast.forecastUnits, equals(30));
      expect(oilForecast.daysOfStockLeft, greaterThan(0));

      final sugarForecast = forecasts.firstWhere((f) => f.product.id == 1);
      expect(sugarForecast.isRising, isFalse);
    });
  });
}
