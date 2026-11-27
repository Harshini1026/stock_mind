import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/data/database/database_seeder.dart';
import 'package:stock_mind/data/repositories/product_repository.dart';
import 'package:stock_mind/data/repositories/providers.dart';
import 'package:stock_mind/data/repositories/stock_movement_repository.dart';
import 'package:stock_mind/presentation/inventory/inventory_screen.dart';
import 'package:stock_mind/presentation/inventory/product_detail_screen.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('Inventory Screen Widget Tests', () {
    testWidgets(
      'Search matches Tamil alias and quick filter filters low stock',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final db = AppDatabase(NativeDatabase.memory());
        final seeder = DatabaseSeeder(db);
        await seeder.seedDeterministic();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const MaterialApp(home: InventoryScreen()),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        // 1. All products loaded
        expect(find.text('White Refined Sugar'), findsOneWidget);
        expect(find.text('Ponni Boiled Rice'), findsOneWidget);

        // 2. Search by Tamil alias "sakkarai"
        await tester.enterText(find.byType(TextField).first, 'sakkarai');
        await tester.pump(const Duration(milliseconds: 300));

        // Only Sugar matches
        expect(find.text('White Refined Sugar'), findsOneWidget);
        expect(find.text('Ponni Boiled Rice'), findsNothing);

        // Clear search
        await tester.tap(find.byIcon(Icons.clear_rounded));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Ponni Boiled Rice'), findsOneWidget);

        // 3. Quick Filter: "Low stock"
        await tester.tap(find.text('⚠️ Low stock'));
        await tester.pump(const Duration(milliseconds: 300));

        // Exactly the 3 low-stock items appear
        expect(find.text('Surf Excel Easy Wash'), findsOneWidget);
        expect(find.text('Aachi Turmeric Powder'), findsOneWidget);
        expect(find.text("Narasu's Filter Coffee Powder"), findsOneWidget);
        expect(find.text('Ponni Boiled Rice'), findsNothing);

        // Quick Filter: "Expiring soon"
        await tester.tap(find.text('⏰ Expiring soon'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Aavin Toned Milk'), findsOneWidget);
        expect(find.text('Maggi 2-Minute Masala Noodles'), findsOneWidget);
        expect(find.text('Ponni Boiled Rice'), findsNothing);

        // Flush Drift stream closure timers
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 100));
      },
    );

    testWidgets('ProductDetailScreen displays details and pricing correctly', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = AppDatabase(NativeDatabase.memory());
      final seeder = DatabaseSeeder(db);
      await seeder.seedDeterministic();

      final allProducts = await ProductRepository(db).getAllProducts();
      final surfExcel = allProducts.firstWhere(
        (p) => p.name.contains('Surf Excel'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            home: ProductDetailScreen(productId: surfExcel.id),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      // Verify product hero & fields
      expect(find.text(surfExcel.name), findsAtLeastNWidgets(1));
      expect(
        find.text('Adjust Stock (Add / Remove / Set Count)'),
        findsOneWidget,
      );
      expect(find.text('Pricing & Supply Chain'), findsOneWidget);
      expect(find.text('Selling Price'), findsOneWidget);
      expect(find.text('Cost Price'), findsOneWidget);

      // Flush Drift stream closure timers
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 100));
    });
  });

  group('Atomic Stock Adjustment Unit Tests', () {
    test(
      'adjustStock adds stock and creates purchase movement in a single transaction',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        final seeder = DatabaseSeeder(db);
        await seeder.seedDeterministic();

        final productRepo = ProductRepository(db);
        final movementRepo = StockMovementRepository(db);

        final initialProduct = (await productRepo.getAllProducts()).firstWhere(
          (p) => p.name.contains('Surf Excel'),
        );
        expect(initialProduct.stock, equals(4.0));

        // Perform atomic stock addition (+10)
        await productRepo.adjustStock(
          productId: initialProduct.id,
          newStock: 14.0,
          quantityChange: 10.0,
          movementType: 'purchase',
          note: 'Restock shipment received',
        );

        // Verify product stock is updated
        final updatedProduct = await productRepo.getProductById(
          initialProduct.id,
        );
        expect(updatedProduct!.stock, equals(14.0));

        // Verify stock movement was recorded
        final movements = await movementRepo.getMovementsForProduct(
          initialProduct.id,
        );
        expect(movements.first.quantityChange, equals(10.0));
        expect(movements.first.stockAfter, equals(14.0));
        expect(movements.first.type, equals('purchase'));
        expect(movements.first.note, equals('Restock shipment received'));

        // Perform removal (-4)
        await productRepo.adjustStock(
          productId: initialProduct.id,
          newStock: 10.0,
          quantityChange: -4.0,
          movementType: 'manual',
          note: 'Damaged item deduction',
        );

        final secondUpdate = await productRepo.getProductById(
          initialProduct.id,
        );
        expect(secondUpdate!.stock, equals(10.0));

        final updatedMovements = await movementRepo.getMovementsForProduct(
          initialProduct.id,
        );
        expect(updatedMovements.first.quantityChange, equals(-4.0));
        expect(updatedMovements.first.stockAfter, equals(10.0));
        expect(updatedMovements.first.type, equals('manual'));

        await db.close();
      },
    );

    test('addProductWithOpeningStock records initial stock movement', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final seeder = DatabaseSeeder(db);
      await seeder.seedDeterministic();

      final productRepo = ProductRepository(db);
      final movementRepo = StockMovementRepository(db);

      final newProduct = ProductsCompanion.insert(
        name: 'Organic Jaggery',
        aliases: 'jaggery,vellam,gur',
        category: 'Staples',
        unit: 'kg',
        sellingPrice: 80.0,
        costPrice: 65.0,
        stock: 25.0,
        safetyStock: 5.0,
        supplierDeliveryDays: 2,
      );

      final id = await productRepo.addProductWithOpeningStock(
        product: newProduct,
        note: 'Initial batch count',
      );

      final created = await productRepo.getProductById(id);
      expect(created!.name, equals('Organic Jaggery'));
      expect(created.stock, equals(25.0));

      final movements = await movementRepo.getMovementsForProduct(id);
      expect(movements.length, equals(1));
      expect(movements.first.quantityChange, equals(25.0));
      expect(movements.first.stockAfter, equals(25.0));
      expect(movements.first.type, equals('manual'));
      expect(movements.first.note, equals('Initial batch count'));

      await db.close();
    });
  });
}
