import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/data/database/database_seeder.dart';
import 'package:stock_mind/data/repositories/product_repository.dart';
import 'package:stock_mind/data/repositories/sales_repository.dart';
import 'package:stock_mind/domain/billing/cart_models.dart';

void main() {
  group('Bill Checkout Atomic Transaction Integration Tests', () {
    late AppDatabase db;
    late ProductRepository productRepo;
    late SalesRepository salesRepo;
    late List<Product> products;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      final seeder = DatabaseSeeder(db);
      await seeder.seedDeterministic();

      productRepo = ProductRepository(db);
      salesRepo = SalesRepository(db);
      products = await productRepo.getAllProducts();
    });

    tearDown(() async {
      await db.close();
    });

    test('successfully checks out multi-item bill in one atomic transaction', () async {
      final p1 = products.firstWhere((p) => p.name == 'White Refined Sugar');
      final p2 = products.firstWhere((p) => p.name == 'Gold Winner Sunflower Oil');

      final initialStock1 = p1.stock;
      final initialStock2 = p2.stock;
      final initialSalesCount = await salesRepo.getSalesCount();

      final cartItems = [
        CartItem(
          product: p1,
          quantity: 2.0,
          unitPrice: p1.sellingPrice,
          unitCost: p1.costPrice,
        ),
        CartItem(
          product: p2,
          quantity: 1.0,
          unitPrice: p2.sellingPrice,
          unitCost: p2.costPrice,
        ),
      ];

      final total = 2.0 * p1.sellingPrice + 1.0 * p2.sellingPrice;
      final result = await salesRepo.recordBillSaleAtomic(
        items: cartItems,
        totalAmount: total,
        paymentMode: 'UPI',
        source: 'manual',
      );

      expect(result.saleId, greaterThan(0));
      expect(result.totalAmount, total);
      expect(result.paymentMode, 'UPI');
      expect(result.newStockMap[p1.id], initialStock1 - 2.0);
      expect(result.newStockMap[p2.id], initialStock2 - 1.0);

      // Verify DB updates
      final updatedP1 = await productRepo.getProductById(p1.id);
      final updatedP2 = await productRepo.getProductById(p2.id);
      expect(updatedP1!.stock, initialStock1 - 2.0);
      expect(updatedP2!.stock, initialStock2 - 1.0);

      final newSalesCount = await salesRepo.getSalesCount();
      expect(newSalesCount, initialSalesCount + 1);

      final sale = await salesRepo.getSaleById(result.saleId);
      expect(sale, isNotNull);
      expect(sale!.totalAmount, total);
      expect(sale.paymentMode, 'UPI');
      expect(sale.source, 'manual');

      final saleItems = await salesRepo.getItemsForSale(result.saleId);
      expect(saleItems.length, 2);

      // Verify stock movements logged
      final movements = await (db.select(db.stockMovements)
            ..where((tbl) => tbl.productId.isIn([p1.id, p2.id])))
          .get();
      final p1Movements = movements.where((m) => m.productId == p1.id).toList();
      expect(p1Movements.any((m) => m.quantityChange == -2.0 && m.type == 'sale'), isTrue);
    });

    test('rolls back completely if any line exceeds stock', () async {
      final p1 = products.firstWhere((p) => p.name == 'White Refined Sugar');
      final p2 = products.firstWhere((p) => p.name == 'Gold Winner Sunflower Oil');

      final initialStock1 = p1.stock;
      final initialStock2 = p2.stock;
      final initialSalesCount = await salesRepo.getSalesCount();

      final cartItems = [
        CartItem(
          product: p1,
          quantity: 2.0,
          unitPrice: p1.sellingPrice,
          unitCost: p1.costPrice,
        ),
        CartItem(
          product: p2,
          quantity: p2.stock + 50.0, // Exceeds available stock!
          unitPrice: p2.sellingPrice,
          unitCost: p2.costPrice,
        ),
      ];

      expect(
        () => salesRepo.recordBillSaleAtomic(
          items: cartItems,
          totalAmount: 500.0,
          paymentMode: 'Cash',
          source: 'voice',
        ),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('${p2.name}-la ${p2.stock.toInt()} dhaan irukku'),
        )),
      );

      // Verify ROLLBACK: no changes occurred anywhere
      final updatedP1 = await productRepo.getProductById(p1.id);
      final updatedP2 = await productRepo.getProductById(p2.id);
      expect(updatedP1!.stock, initialStock1);
      expect(updatedP2!.stock, initialStock2);

      final newSalesCount = await salesRepo.getSalesCount();
      expect(newSalesCount, initialSalesCount);
    });
  });
}
