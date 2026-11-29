import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/domain/analytics/category_sales_helper.dart';

void main() {
  group('CategorySalesCalculator', () {
    final now = DateTime(2026, 11, 29, 12, 0, 0);

    final productSugar = Product(
      id: 1,
      name: 'Sugar',
      aliases: 'sugar',
      unit: 'kg',
      sellingPrice: 40.0,
      costPrice: 35.0,
      stock: 50.0,
      safetyStock: 10.0,
      supplierDeliveryDays: 1,
      category: 'Staples',
    );

    final productOil = Product(
      id: 2,
      name: 'Sunflower Oil',
      aliases: 'oil',
      unit: 'litre',
      sellingPrice: 120.0,
      costPrice: 100.0,
      stock: 30.0,
      safetyStock: 5.0,
      supplierDeliveryDays: 2,
      category: 'Oils',
    );

    final productTea = Product(
      id: 3,
      name: 'Tea Powder',
      aliases: 'tea',
      unit: 'packet',
      sellingPrice: 80.0,
      costPrice: 65.0,
      stock: 20.0,
      safetyStock: 5.0,
      supplierDeliveryDays: 1,
      category: 'Beverages',
    );

    test('computes category shares and percentages accurately', () {
      final sales = [
        Sale(
          id: 101,
          createdAt: now.subtract(const Duration(days: 2)),
          totalAmount: 400.0,
          source: 'manual',
          paymentMode: 'cash',
        ),
        Sale(
          id: 102,
          createdAt: now.subtract(const Duration(days: 1)),
          totalAmount: 600.0,
          source: 'voice',
          paymentMode: 'upi',
        ),
      ];

      final saleItems = [
        // Sale 101: 5 kg Sugar (40 * 5 = 200), 1 Oil (120 * 1 = 120), 1 Tea (80 * 1 = 80) -> Total 400
        SaleItem(
          id: 1,
          saleId: 101,
          productId: 1,
          quantity: 5.0,
          unitPrice: 40.0,
          unitCost: 35.0,
        ),
        SaleItem(
          id: 2,
          saleId: 101,
          productId: 2,
          quantity: 1.0,
          unitPrice: 120.0,
          unitCost: 100.0,
        ),
        SaleItem(
          id: 3,
          saleId: 101,
          productId: 3,
          quantity: 1.0,
          unitPrice: 80.0,
          unitCost: 65.0,
        ),

        // Sale 102: 4 Oils (120 * 4 = 480), 3 Sugars (40 * 3 = 120) -> Total 600
        SaleItem(
          id: 4,
          saleId: 102,
          productId: 2,
          quantity: 4.0,
          unitPrice: 120.0,
          unitCost: 100.0,
        ),
        SaleItem(
          id: 5,
          saleId: 102,
          productId: 1,
          quantity: 3.0,
          unitPrice: 40.0,
          unitCost: 35.0,
        ),
      ];

      // Totals:
      // Oils: 120 + 480 = 600 (60.0%)
      // Staples: 200 + 120 = 320 (32.0%)
      // Beverages: 80 (8.0%)
      // Grand total = 1000.0

      final shares = CategorySalesCalculator.computeCategoryShares(
        saleItems: saleItems,
        products: [productSugar, productOil, productTea],
        sales: sales,
      );

      expect(shares.length, 3);

      // Ranked 1: Oils (600 / 60%)
      expect(shares[0].category, 'Oils');
      expect(shares[0].totalRevenue, 600.0);
      expect(shares[0].percentage, closeTo(60.0, 0.01));
      expect(shares[0].totalQuantity, 5.0);

      // Ranked 2: Staples (320 / 32%)
      expect(shares[1].category, 'Staples');
      expect(shares[1].totalRevenue, 320.0);
      expect(shares[1].percentage, closeTo(32.0, 0.01));
      expect(shares[1].totalQuantity, 8.0);

      // Ranked 3: Beverages (80 / 8%)
      expect(shares[2].category, 'Beverages');
      expect(shares[2].totalRevenue, 80.0);
      expect(shares[2].percentage, closeTo(8.0, 0.01));
      expect(shares[2].totalQuantity, 1.0);
    });

    test('respects date filter range', () {
      final sales = [
        Sale(
          id: 201,
          createdAt: now.subtract(const Duration(days: 10)),
          totalAmount: 100.0,
          source: 'manual',
          paymentMode: 'cash',
        ),
        Sale(
          id: 202,
          createdAt: now.subtract(const Duration(days: 2)),
          totalAmount: 200.0,
          source: 'manual',
          paymentMode: 'cash',
        ),
      ];

      final saleItems = [
        SaleItem(
          id: 10,
          saleId: 201,
          productId: 1,
          quantity: 2.5,
          unitPrice: 40.0,
          unitCost: 35.0,
        ),
        SaleItem(
          id: 11,
          saleId: 202,
          productId: 2,
          quantity: 1.0,
          unitPrice: 120.0,
          unitCost: 100.0,
        ),
      ];

      // Filtering for last 7 days only includes Sale 202
      final shares = CategorySalesCalculator.computeCategoryShares(
        saleItems: saleItems,
        products: [productSugar, productOil],
        sales: sales,
        startDate: now.subtract(const Duration(days: 7)),
        endDate: now,
      );

      expect(shares.length, 1);
      expect(shares.first.category, 'Oils');
      expect(shares.first.totalRevenue, 120.0);
      expect(shares.first.percentage, 100.0);
    });

    test('returns empty list for empty inputs', () {
      expect(
        CategorySalesCalculator.computeCategoryShares(
          saleItems: [],
          products: [productSugar],
          sales: [],
        ),
        isEmpty,
      );
    });
  });
}
