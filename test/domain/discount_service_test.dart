import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/domain/services/discount_service.dart';

void main() {
  const service = DiscountService();
  final now = DateTime(2026, 11, 27, 12, 0, 0);

  group('DiscountService - Prompt Example & Profit Safety Rules', () {
    test('exact prompt example: price 10, cost 8, 5% gives 9.50, profit per unit 1.50, is safe', () {
      final biscuit = Product(
        id: 1,
        name: 'Glucose Biscuit',
        aliases: 'biscuit',
        unit: 'packet',
        sellingPrice: 10.0,
        costPrice: 8.0,
        stock: 50.0,
        safetyStock: 10.0,
        supplierDeliveryDays: 2,
        category: 'Snacks',
      );

      final result = service.evaluateDiscount(biscuit, discountPercent: 5.0);

      // Price: 10, Cost: 8, 5% discount: 9.50
      expect(result.currentPrice, equals(10.0));
      expect(result.costPrice, equals(8.0));
      expect(result.discountedPrice, equals(9.50));
      expect(result.profitPerUnitBefore, equals(2.00));
      expect(result.profitPerUnitAfter, equals(1.50));
      expect(result.marginPercentBefore, equals(20.0));
      expect(result.marginPercentAfter, closeTo(15.789, 0.001)); // 1.50 / 9.50 * 100 = 15.789%
      expect(result.breakEvenDiscountPercent, equals(20.0));
      expect(result.isSafe, isTrue);
      expect(result.stockValueLocked, equals(50.0 * 8.0)); // 400.0
      expect(result.explanation, contains('Safe to discount!'));
    });

    test('discount refused when 5% discount would cause price to drop below cost (margin romba kammi)', () {
      final lowMarginItem = Product(
        id: 2,
        name: 'Razor Blade',
        aliases: 'blade',
        unit: 'piece',
        sellingPrice: 100.0,
        costPrice: 97.0, // Only 3% gross margin
        stock: 40.0,
        safetyStock: 5.0,
        supplierDeliveryDays: 2,
        category: 'Personal Care',
      );

      // 5% of 100 is 5 => discounted price is 95.0, which is BELOW cost 97.0
      final result = service.evaluateDiscount(lowMarginItem, discountPercent: 5.0);

      expect(result.currentPrice, equals(100.0));
      expect(result.costPrice, equals(97.0));
      expect(result.discountedPrice, equals(95.0));
      expect(result.profitPerUnitAfter, equals(-2.0));
      expect(result.isSafe, isFalse);
      expect(result.breakEvenDiscountPercent, equals(3.0));
      expect(result.explanation, contains('Margin romba kammi, discount venaam'));
    });

    test('stockValueLocked calculates correct inventory capital', () {
      final ghee = Product(
        id: 3,
        name: 'Pure Cow Ghee',
        aliases: 'ghee,nei',
        unit: 'litre',
        sellingPrice: 650.0,
        costPrice: 520.0,
        stock: 30.0,
        safetyStock: 5.0,
        supplierDeliveryDays: 3,
        category: 'Dairy',
      );

      final result = service.evaluateDiscount(ghee);
      // 30 * 520 = 15,600
      expect(result.stockValueLocked, equals(15600.0));
    });
  });

  group('DiscountService - analyzeSlowMovers Summary', () {
    test('analyzeSlowMovers evaluates all slow movers and computes total locked capital', () {
      final slowMover1 = Product(
        id: 1,
        name: 'Slow Spice',
        aliases: 'spice',
        unit: 'packet',
        sellingPrice: 200.0,
        costPrice: 150.0,
        stock: 40.0,
        safetyStock: 5.0,
        supplierDeliveryDays: 2,
        category: 'Spices',
      );

      final slowMover2 = Product(
        id: 2,
        name: 'Slow Flour',
        aliases: 'flour',
        unit: 'kg',
        sellingPrice: 50.0,
        costPrice: 48.5, // 5% disc = 47.5 < 48.5 (unsafe)
        stock: 100.0,
        safetyStock: 10.0,
        supplierDeliveryDays: 2,
        category: 'Staples',
      );

      // Sales: each sold only 1 unit (well below 10% of stock)
      final sales = [
        Sale(id: 1, createdAt: now.subtract(const Duration(days: 2)), totalAmount: 250.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 1, quantity: 1.0, unitPrice: 200.0, unitCost: 150.0),
        SaleItem(id: 2, saleId: 1, productId: 2, quantity: 1.0, unitPrice: 50.0, unitCost: 48.5),
      ];

      final summary = service.analyzeSlowMovers(
        [slowMover1, slowMover2],
        items,
        sales,
        now,
      );

      expect(summary.items.length, equals(2));
      // Locked capital: (40 * 150) + (100 * 48.5) = 6000 + 4850 = 10850.0
      expect(summary.totalValueLocked, equals(10850.0));
      expect(summary.safeDiscountCount, equals(1)); // Only Slow Spice is safe
      expect(summary.explanation, contains('capital lock aagi irukku'));
    });
  });
}
