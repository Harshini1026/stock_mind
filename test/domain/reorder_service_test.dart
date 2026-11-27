import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/domain/models/reorder_models.dart';
import 'package:stock_mind/domain/services/reorder_service.dart';

void main() {
  const service = ReorderService();
  final now = DateTime(2026, 11, 27, 12, 0, 0);

  group('ReorderService - Prompt Example & Restock Rules', () {
    test('exact prompt example: stock 18, avg 6/day, delivery 2 days, safety 5 advises reorder tomorrow', () {
      final sugar = Product(
        id: 1,
        name: 'Sugar',
        aliases: 'sugar,sakkarai',
        unit: 'kg',
        sellingPrice: 46.0,
        costPrice: 40.0,
        stock: 18.0,
        safetyStock: 5.0,
        supplierDeliveryDays: 2,
        category: 'Staples',
      );

      final result = service.evaluateProductReorder(
        sugar,
        [],
        [],
        now,
        overrideAverageDailySales: 6.0,
      );

      // 18 - (6 * 2) = 18 - 12 = 6. 6 > 5 (above safety stock).
      expect(result.expectedStockAtDelivery, equals(6.0));
      expect(result.needsReorder, isFalse);
      expect(result.urgency, equals(UrgencyLevel.soon)); // Days left = 18 / 6 = 3 <= 2 + 2

      // Prompt requirement: "Sugar: stock 18, daily average 6, supplier delivery 2 days. Naalaiku reorder pannunga."
      expect(result.explanation, equals('Sugar: stock 18, daily average 6, supplier delivery 2 days. Naalaiku reorder pannunga.'));
    });

    test('urgent reorder triggered when stock <= safetyStock', () {
      final tea = Product(
        id: 2,
        name: 'Tea Powder',
        aliases: 'tea',
        unit: 'packet',
        sellingPrice: 120.0,
        costPrice: 95.0,
        stock: 4.0,
        safetyStock: 10.0, // 4 <= 10
        supplierDeliveryDays: 2,
        category: 'Beverages',
      );

      final result = service.evaluateProductReorder(
        tea,
        [],
        [],
        now,
        overrideAverageDailySales: 3.0,
      );

      expect(result.needsReorder, isTrue);
      expect(result.urgency, equals(UrgencyLevel.urgent));
      // Suggested qty = (7 * 3 + 10 - 4) = 21 + 10 - 4 = 27
      expect(result.suggestedQuantity, equals(27));
      expect(result.estimatedLineCost, equals(27 * 95.0));
      expect(result.explanation, contains('Udane innaike reorder pannunga'));
    });

    test('urgent reorder triggered when days of stock left <= delivery days', () {
      final dal = Product(
        id: 3,
        name: 'Toor Dal',
        aliases: 'dal',
        unit: 'kg',
        sellingPrice: 160.0,
        costPrice: 140.0,
        stock: 12.0,
        safetyStock: 8.0,
        supplierDeliveryDays: 3,
        category: 'Pulses',
      );

      // Average 5 kg/day. Days left = 12 / 5 = 2.4 days <= 3 days delivery
      final result = service.evaluateProductReorder(
        dal,
        [],
        [],
        now,
        overrideAverageDailySales: 5.0,
      );

      expect(result.needsReorder, isTrue);
      expect(result.urgency, equals(UrgencyLevel.urgent));
      expect(result.daysOfStockLeft, equals(2.4));
      // Qty: (7 * 5 + 8 - 12) = 35 + 8 - 12 = 31
      expect(result.suggestedQuantity, equals(31));
    });

    test('expired product is strictly excluded from reorder recommendation', () {
      final expiredMilk = Product(
        id: 4,
        name: 'Expired Milk',
        aliases: 'milk',
        unit: 'packet',
        sellingPrice: 30.0,
        costPrice: 24.0,
        stock: 2.0,
        safetyStock: 10.0, // Low stock, but expired!
        supplierDeliveryDays: 1,
        expiryDate: now.subtract(const Duration(days: 2)), // Expired 2 days ago
        category: 'Dairy',
      );

      final result = service.evaluateProductReorder(
        expiredMilk,
        [],
        [],
        now,
        overrideAverageDailySales: 10.0,
      );

      expect(result.isExpired, isTrue);
      expect(result.needsReorder, isFalse);
      expect(result.suggestedQuantity, equals(0));
      expect(result.explanation, contains('Product expired. Reorder seiyyaatheergal'));
    });

    test('zero sales product with healthy stock does not trigger reorder', () {
      final spices = Product(
        id: 5,
        name: 'Cumin Seeds',
        aliases: 'jeera',
        unit: 'packet',
        sellingPrice: 80.0,
        costPrice: 60.0,
        stock: 20.0,
        safetyStock: 5.0,
        supplierDeliveryDays: 2,
        category: 'Spices',
      );

      final result = service.evaluateProductReorder(
        spices,
        [],
        [],
        now,
        overrideAverageDailySales: 0.0,
      );

      expect(result.needsReorder, isFalse);
      expect(result.urgency, equals(UrgencyLevel.ok));
      expect(result.suggestedQuantity, equals(0));
      expect(result.daysOfStockLeft, equals(999.0));
      expect(result.explanation, contains('Stock podhumaana alavu irukku'));
    });
  });

  group('ReorderService - suggestOrders Batch Aggregation', () {
    test('suggestOrders ranks urgent before soon and calculates total purchase cost', () {
      final urgentItem = Product(
        id: 1,
        name: 'Detergent',
        aliases: 'surf',
        unit: 'packet',
        sellingPrice: 120.0,
        costPrice: 100.0,
        stock: 2.0,
        safetyStock: 10.0,
        supplierDeliveryDays: 2,
        category: 'Household',
      );

      final soonItem = Product(
        id: 2,
        name: 'Sugar',
        aliases: 'sugar',
        unit: 'kg',
        sellingPrice: 46.0,
        costPrice: 40.0,
        stock: 18.0,
        safetyStock: 5.0,
        supplierDeliveryDays: 2,
        category: 'Staples',
      );

      final okItem = Product(
        id: 3,
        name: 'Rice',
        aliases: 'rice',
        unit: 'kg',
        sellingPrice: 60.0,
        costPrice: 50.0,
        stock: 150.0,
        safetyStock: 30.0,
        supplierDeliveryDays: 2,
        category: 'Staples',
      );

      // Create fake sales so detergent has 3/day and sugar has 6/day
      final sales = [
        Sale(id: 1, createdAt: now.subtract(const Duration(days: 1)), totalAmount: 1000.0, source: 'manual'),
      ];
      final items = [
        SaleItem(id: 1, saleId: 1, productId: 1, quantity: 21.0, unitPrice: 120.0, unitCost: 100.0), // 21/7 = 3/day
        SaleItem(id: 2, saleId: 1, productId: 2, quantity: 42.0, unitPrice: 46.0, unitCost: 40.0),  // 42/7 = 6/day
        SaleItem(id: 3, saleId: 1, productId: 3, quantity: 7.0, unitPrice: 60.0, unitCost: 50.0),   // 7/7 = 1/day
      ];

      final batch = service.suggestOrders(
        [urgentItem, soonItem, okItem],
        items,
        sales,
        now,
      );

      // urgentItem must be first
      expect(batch.items.first.product.name, equals('Detergent'));
      expect(batch.items.first.urgency, equals(UrgencyLevel.urgent));
      expect(batch.urgentCount, equals(1));
      expect(batch.totalEstimatedCost, greaterThan(0.0));
      expect(batch.explanation, contains('1 products udane reorder theva'));
    });
  });
}
