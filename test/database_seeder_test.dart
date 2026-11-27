import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/data/database/database_seeder.dart';
import 'package:stock_mind/data/repositories/product_repository.dart';
import 'package:stock_mind/data/repositories/sales_repository.dart';

void main() {
  late AppDatabase db;
  late DatabaseSeeder seeder;
  late ProductRepository productRepo;
  late SalesRepository salesRepo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    seeder = DatabaseSeeder(db);
    productRepo = ProductRepository(db);
    salesRepo = SalesRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('DatabaseSeeder seeds exactly 15 products with all constraints satisfied', () async {
    final didSeed = await seeder.seedIfEmpty();
    expect(didSeed, isTrue);

    // 1. Total products count = 15
    final count = await productRepo.getProductCount();
    expect(count, equals(15));

    // 2. Exactly 3 low stock items (stock <= safety stock)
    final lowStock = await productRepo.getLowStockProducts();
    expect(lowStock.length, equals(3));
    final lowStockNames = lowStock.map((p) => p.name).toList();
    expect(lowStockNames.any((name) => name.contains('Surf Excel')), isTrue);
    expect(lowStockNames.any((name) => name.contains('Turmeric')), isTrue);
    expect(lowStockNames.any((name) => name.contains('Coffee')), isTrue);

    // 3. Exactly 2 products expiring within 10 days
    final expiring = await productRepo.getExpiringProducts(10);
    expect(expiring.length, equals(2));
    final expiringNames = expiring.map((p) => p.name).toList();
    expect(expiringNames.any((name) => name.contains('Milk')), isTrue);
    expect(expiringNames.any((name) => name.contains('Noodles')), isTrue);

    // 4. Supplier delivery days between 1 and 3
    final allProducts = await productRepo.getAllProducts();
    for (final p in allProducts) {
      expect(p.supplierDeliveryDays, inInclusiveRange(1, 3));
    }

    // 5. Sales count generated across 30 days
    final salesCount = await salesRepo.getSalesCount();
    expect(salesCount, greaterThan(200));

    // 6. Today's sales non-zero
    final todaySales = await salesRepo.getTodaySalesTotal();
    expect(todaySales, greaterThan(0));

    // 7. Re-running seeder does not duplicate (runs only if empty)
    final secondRun = await seeder.seedIfEmpty();
    expect(secondRun, isFalse);
    expect(await productRepo.getProductCount(), equals(15));
  });
}
