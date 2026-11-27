import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/domain/services/metrics_service.dart';

void main() {
  group('MetricsService Date & Sales Calculations', () {
    final now = DateTime(2026, 11, 27, 14, 0);
    final today = DateTime(2026, 11, 27);
    final yesterday = DateTime(2026, 11, 26);

    final sampleSales = [
      Sale(id: 1, createdAt: DateTime(2026, 11, 27, 9, 30), totalAmount: 500.0, source: 'manual'),
      Sale(id: 2, createdAt: DateTime(2026, 11, 27, 18, 15), totalAmount: 1500.0, source: 'voice'),
      Sale(id: 3, createdAt: DateTime(2026, 11, 26, 11, 0), totalAmount: 1200.0, source: 'manual'),
      Sale(id: 4, createdAt: DateTime(2026, 11, 24, 15, 0), totalAmount: 800.0, source: 'manual'),
    ];

    test('calculateDaySales sums correctly for calendar day regardless of time', () {
      final todaySales = MetricsService.calculateDaySales(sampleSales, today);
      expect(todaySales, equals(2000.0));

      final yesterdaySales = MetricsService.calculateDaySales(sampleSales, yesterday);
      expect(yesterdaySales, equals(1200.0));

      final emptyDaySales = MetricsService.calculateDaySales(sampleSales, DateTime(2026, 11, 25));
      expect(emptyDaySales, equals(0.0));
    });

    test('calculateTotalRevenue sums all sales', () {
      final total = MetricsService.calculateTotalRevenue(sampleSales);
      expect(total, equals(4000.0));

      expect(MetricsService.calculateTotalRevenue([]), equals(0.0));
    });

    test('calculateLast7DaysSales creates 7 chronological points with empty days zeroed', () {
      final points = MetricsService.calculateLast7DaysSales(sampleSales, now);

      expect(points.length, equals(7));
      // First point should be 6 days before today (Nov 21)
      expect(points.first.date.day, equals(21));
      // Last point should be today (Nov 27)
      expect(points.last.date.day, equals(27));
      expect(points.last.isToday, isTrue);
      expect(points.last.amount, equals(2000.0));

      // Nov 26 (index 5)
      expect(points[5].amount, equals(1200.0));
      expect(points[5].isToday, isFalse);

      // Nov 25 (index 4 - no sales)
      expect(points[4].amount, equals(0.0));
    });
  });

  group('MetricsService Profit & Expense Logic', () {
    test('calculateCostOfGoodsSold computes correct cost from sale items', () {
      final items = [
        const SaleItem(id: 1, saleId: 1, productId: 1, quantity: 2.0, unitPrice: 60.0, unitCost: 50.0),
        const SaleItem(id: 2, saleId: 1, productId: 2, quantity: 1.0, unitPrice: 145.0, unitCost: 125.0),
      ];
      // 2 * 50 + 1 * 125 = 225.0
      expect(MetricsService.calculateCostOfGoodsSold(items), equals(225.0));
      expect(MetricsService.calculateCostOfGoodsSold([]), equals(0.0));
    });

    test('calculateDailyExpenseShare safely handles zero days and empty list', () {
      final sampleExpenses = [
        Expense(id: 1, date: DateTime(2026, 11, 25), category: 'Rent', amount: 3000.0, note: null),
        Expense(id: 2, date: DateTime(2026, 11, 26), category: 'Wages', amount: 6000.0, note: null),
      ];
      // 9000 / 30 = 300.0 per day
      expect(MetricsService.calculateDailyExpenseShare(sampleExpenses, dayWindow: 30), equals(300.0));
      // Divide by zero safe
      expect(MetricsService.calculateDailyExpenseShare(sampleExpenses, dayWindow: 0), equals(0.0));
      expect(MetricsService.calculateDailyExpenseShare(sampleExpenses, dayWindow: -5), equals(0.0));
      expect(MetricsService.calculateDailyExpenseShare([], dayWindow: 30), equals(0.0));
    });

    test('calculateEstimatedProfit subtracts COGS and expense share from sales', () {
      final profit = MetricsService.calculateEstimatedProfit(
        todaySales: 5000.0,
        todayCostOfGoods: 3500.0,
        dailyExpenseShare: 400.0,
      );
      // 5000 - 3500 - 400 = 1100.0
      expect(profit, equals(1100.0));
    });
  });

  group('MetricsService Stock & Expiry Checks', () {
    final refDate = DateTime(2026, 11, 27);

    test('isLowStock detects stock <= safetyStock', () {
      final lowStockProduct = const Product(
        id: 1,
        name: 'Detergent',
        aliases: 'detergent,surf',
        unit: 'packet',
        sellingPrice: 120.0,
        costPrice: 95.0,
        stock: 5.0,
        safetyStock: 10.0,
        supplierDeliveryDays: 2,
        expiryDate: null,
        category: 'Household Care',
      );
      expect(MetricsService.isLowStock(lowStockProduct), isTrue);

      final normalProduct = lowStockProduct.copyWith(stock: 15.0);
      expect(MetricsService.isLowStock(normalProduct), isFalse);
    });

    test('isExpiringSoon correctly identifies products expiring within 10 days', () {
      final expiringProduct = Product(
        id: 1,
        name: 'Milk',
        aliases: 'milk,paal',
        unit: 'packet',
        sellingPrice: 30.0,
        costPrice: 26.0,
        stock: 10.0,
        safetyStock: 5.0,
        supplierDeliveryDays: 1,
        expiryDate: DateTime(2026, 11, 30), // 3 days away
        category: 'Dairy',
      );
      expect(MetricsService.isExpiringSoon(expiringProduct, refDate, withinDays: 10), isTrue);

      final farFutureProduct = expiringProduct.copyWith(expiryDate: Value(DateTime(2027, 5, 1)));
      expect(MetricsService.isExpiringSoon(farFutureProduct, refDate, withinDays: 10), isFalse);

      final pastExpiredProduct = expiringProduct.copyWith(expiryDate: Value(DateTime(2026, 11, 20)));
      expect(MetricsService.isExpiringSoon(pastExpiredProduct, refDate, withinDays: 10), isFalse);
      expect(MetricsService.isExpired(pastExpiredProduct, refDate), isTrue);
    });
  });

  group('MetricsService AI Tanglish Summary Logic', () {
    test('generates adhigam when today is greater than yesterday', () {
      final summary = MetricsService.generateAiSummary(
        todaySales: 10000.0,
        yesterdaySales: 8000.0,
        lowStockCount: 3,
      );
      expect(summary, contains('Innaiku sales ₹10,000.'));
      expect(summary, contains('Nethu vida 25% adhigam.'));
      expect(summary, contains('3 products low stock-la irukku.'));
    });

    test('generates kammi when today is less than yesterday', () {
      final summary = MetricsService.generateAiSummary(
        todaySales: 7000.0,
        yesterdaySales: 10000.0,
        lowStockCount: 0,
      );
      expect(summary, contains('Innaiku sales ₹7,000.'));
      expect(summary, contains('Nethu vida 30% kammi.'));
      expect(summary, contains('Stock ellam nallaa irukku.'));
    });

    test('handles zero yesterday sales gracefully', () {
      final summary = MetricsService.generateAiSummary(
        todaySales: 5000.0,
        yesterdaySales: 0.0,
        lowStockCount: 2,
      );
      expect(summary, contains('Innaiku sales ₹5,000.'));
      expect(summary, isNot(contains('NaN')));
      expect(summary, isNot(contains('Infinity')));
      expect(summary, contains('2 products low stock-la irukku.'));
    });
  });
}
