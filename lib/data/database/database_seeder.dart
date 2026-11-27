import 'dart:math';
import 'package:drift/drift.dart';
import 'app_database.dart';

/// Deterministic database seeder for Phase 1.
/// Runs only on first launch when database is empty.
class DatabaseSeeder {
  final AppDatabase db;

  DatabaseSeeder(this.db);

  /// Seeds data only if the database currently has zero products.
  /// Returns true if seeding occurred, false if skipped.
  Future<bool> seedIfEmpty() async {
    final existingCount = await (db.selectOnly(db.products)
          ..addColumns([db.products.id.count()]))
        .map((row) => row.read(db.products.id.count()) ?? 0)
        .getSingle();

    if (existingCount > 0) {
      return false; // Already seeded
    }

    await seedDeterministic();
    return true;
  }

  /// Deterministically populates the database with:
  /// - 15 Indian grocery products
  /// - Exactly 3 low-stock items (stock <= safety stock)
  /// - 2 slow movers (high stock, almost zero sales)
  /// - 2 products expiring within 10 days
  /// - 1-3 supplier delivery days
  /// - 30 days of sales history with seeded Random(42)
  /// - Weekend bumps, sunflower oil trending up over last 7 days
  /// - 30 days of sample expenses (rent share, electricity, transport, wages)
  /// - Today's sales non-zero and slightly higher than yesterday
  Future<void> seedDeterministic() async {
    final random = Random(42);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    await db.transaction(() async {
      // 1. Seed 15 Products
      final rawProducts = <ProductsCompanion>[
        // 1. Rice
        ProductsCompanion.insert(
          name: 'Ponni Boiled Rice',
          aliases: 'rice,arisi,ponni arisi,sona masoori,chawal',
          unit: 'kg',
          sellingPrice: 60.0,
          costPrice: 50.0,
          stock: 140.0,
          safetyStock: 40.0,
          supplierDeliveryDays: 2,
          category: 'Staples',
        ),
        // 2. Sugar
        ProductsCompanion.insert(
          name: 'White Refined Sugar',
          aliases: 'sugar,sakkarai,seeni,white sugar,cheeni',
          unit: 'kg',
          sellingPrice: 46.0,
          costPrice: 40.0,
          stock: 85.0,
          safetyStock: 25.0,
          supplierDeliveryDays: 1,
          category: 'Staples',
        ),
        // 3. Sunflower Oil (Trending up last 7 days)
        ProductsCompanion.insert(
          name: 'Gold Winner Sunflower Oil',
          aliases: 'sunflower oil,oil,ennai,suriyaganthi ennai,gold winner',
          unit: 'litre',
          sellingPrice: 145.0,
          costPrice: 125.0,
          stock: 65.0,
          safetyStock: 20.0,
          supplierDeliveryDays: 2,
          category: 'Oils',
        ),
        // 4. Toor Dal
        ProductsCompanion.insert(
          name: 'Toor Dal',
          aliases: 'toor dal,tuvaram paruppu,paruppu,arhar dal',
          unit: 'kg',
          sellingPrice: 168.0,
          costPrice: 145.0,
          stock: 50.0,
          safetyStock: 15.0,
          supplierDeliveryDays: 2,
          category: 'Pulses',
        ),
        // 5. Salt
        ProductsCompanion.insert(
          name: 'Tata Crystal Salt',
          aliases: 'salt,uppu,kal uppu,tata salt,namak',
          unit: 'packet',
          sellingPrice: 25.0,
          costPrice: 20.0,
          stock: 40.0,
          safetyStock: 15.0,
          supplierDeliveryDays: 1,
          category: 'Staples',
        ),
        // 6. Tea Powder
        ProductsCompanion.insert(
          name: 'Chakra Gold Tea Powder',
          aliases: 'tea,tea powder,chai,theylai,chakra gold',
          unit: 'packet',
          sellingPrice: 110.0,
          costPrice: 90.0,
          stock: 35.0,
          safetyStock: 12.0,
          supplierDeliveryDays: 2,
          category: 'Beverages',
        ),
        // 7. Biscuits
        ProductsCompanion.insert(
          name: 'Parle-G Glucose Biscuits',
          aliases: 'biscuits,biscuit,parle g,cookies,biskut',
          unit: 'packet',
          sellingPrice: 30.0,
          costPrice: 24.0,
          stock: 55.0,
          safetyStock: 15.0,
          supplierDeliveryDays: 1,
          category: 'Snacks',
        ),
        // 8. Wheat Flour
        ProductsCompanion.insert(
          name: 'Aashirvaad Shudh Chakki Atta',
          aliases: 'wheat flour,atta,godhumai maavu,wheat,flour',
          unit: 'packet',
          sellingPrice: 245.0,
          costPrice: 210.0,
          stock: 30.0,
          safetyStock: 10.0,
          supplierDeliveryDays: 2,
          category: 'Staples',
        ),
        // 9. Milk Packet (Expiring Product 1: in 3 days)
        ProductsCompanion.insert(
          name: 'Aavin Toned Milk',
          aliases: 'milk,paal,milk packet,aavin,doodh',
          unit: 'packet',
          sellingPrice: 30.0,
          costPrice: 26.0,
          stock: 22.0,
          safetyStock: 10.0,
          supplierDeliveryDays: 1,
          expiryDate: Value(today.add(const Duration(days: 3))),
          category: 'Dairy',
        ),
        // 10. Soap
        ProductsCompanion.insert(
          name: 'Hamam Herbal Neem Soap',
          aliases: 'soap,bath soap,hamam,neem soap,sabun',
          unit: 'piece',
          sellingPrice: 40.0,
          costPrice: 32.0,
          stock: 42.0,
          safetyStock: 15.0,
          supplierDeliveryDays: 2,
          category: 'Personal Care',
        ),
        // 11. Detergent (Low-Stock Item 1: stock 4 <= safety 10)
        ProductsCompanion.insert(
          name: 'Surf Excel Easy Wash',
          aliases: 'detergent,surf excel,washing powder,salavai thool,rin',
          unit: 'packet',
          sellingPrice: 120.0,
          costPrice: 95.0,
          stock: 4.0,
          safetyStock: 10.0,
          supplierDeliveryDays: 2,
          category: 'Household Care',
        ),
        // 12. Turmeric Powder (Low-Stock Item 2: stock 5 <= safety 12)
        ProductsCompanion.insert(
          name: 'Aachi Turmeric Powder',
          aliases: 'turmeric powder,manjal thool,haldi,manjal,aachi',
          unit: 'packet',
          sellingPrice: 35.0,
          costPrice: 27.0,
          stock: 5.0,
          safetyStock: 12.0,
          supplierDeliveryDays: 3,
          category: 'Spices',
        ),
        // 13. Coffee Powder (Low-Stock Item 3: stock 3 <= safety 8)
        ProductsCompanion.insert(
          name: "Narasu's Filter Coffee Powder",
          aliases: 'coffee powder,kapi thool,filter coffee,bru,narasus',
          unit: 'packet',
          sellingPrice: 95.0,
          costPrice: 75.0,
          stock: 3.0,
          safetyStock: 8.0,
          supplierDeliveryDays: 2,
          category: 'Beverages',
        ),
        // 14. Noodles (Slow Mover 1 + Expiring Product 2: in 8 days)
        ProductsCompanion.insert(
          name: 'Maggi 2-Minute Masala Noodles',
          aliases: 'noodles,maggi,instant noodles,sevai',
          unit: 'packet',
          sellingPrice: 15.0,
          costPrice: 12.0,
          stock: 95.0,
          safetyStock: 15.0,
          supplierDeliveryDays: 2,
          expiryDate: Value(today.add(const Duration(days: 8))),
          category: 'Instant Food',
        ),
        // 15. Chips (Slow Mover 2)
        ProductsCompanion.insert(
          name: 'Bingo Potato Chips',
          aliases: 'chips,bingo,mad angles,lays,crisps,wafers',
          unit: 'packet',
          sellingPrice: 20.0,
          costPrice: 16.0,
          stock: 85.0,
          safetyStock: 15.0,
          supplierDeliveryDays: 2,
          category: 'Snacks',
        ),
      ];

      final insertedProductIds = <int>[];
      for (final p in rawProducts) {
        final id = await db.into(db.products).insert(p);
        insertedProductIds.add(id);
      }

      final insertedProducts = await db.select(db.products).get();
      final productMap = {for (final p in insertedProducts) p.id: p};

      // Helper product references
      final oilProduct = insertedProducts.firstWhere((p) => p.aliases.contains('sunflower oil'));
      final noodlesProduct = insertedProducts.firstWhere((p) => p.aliases.contains('noodles'));
      final chipsProduct = insertedProducts.firstWhere((p) => p.aliases.contains('chips'));

      // Regular fast/medium products (excluding slow movers 14 & 15)
      final regularProducts = insertedProducts
          .where((p) => p.id != noodlesProduct.id && p.id != chipsProduct.id)
          .toList();

      double yesterdayTotalSales = 0.0;
      double todayTotalSales = 0.0;

      // 2. Generate 30 days of Sales and Stock Movements (from day 29 ago to day 0 = today)
      for (int dayOffset = 29; dayOffset >= 0; dayOffset--) {
        final dayDate = today.subtract(Duration(days: dayOffset));
        final isWeekend = dayDate.weekday == DateTime.saturday || dayDate.weekday == DateTime.sunday;

        // Weekend bumps: 11-15 transactions vs 6-9 on weekdays
        final baseTransactionCount = isWeekend
            ? (11 + random.nextInt(5))
            : (6 + random.nextInt(4));

        double currentDaySalesSum = 0.0;

        for (int t = 0; t < baseTransactionCount; t++) {
          // Spread transactions from 8:00 AM to 9:30 PM
          final hour = 8 + (t * (13 / baseTransactionCount)).floor() + random.nextInt(2);
          final minute = random.nextInt(60);
          final saleTimestamp = DateTime(
            dayDate.year,
            dayDate.month,
            dayDate.day,
            hour.clamp(7, 22),
            minute,
          );

          final source = random.nextDouble() < 0.35 ? 'voice' : 'manual';

          // Pick 1 to 3 items per customer sale
          final itemsCount = 1 + random.nextInt(3);
          final selectedProducts = <Product>[];

          // Check for oil trending up over the last 7 days (dayOffset <= 6)
          if (dayOffset <= 6 && random.nextDouble() < (0.45 + (6 - dayOffset) * 0.08)) {
            selectedProducts.add(oilProduct);
          }

          // Slow movers selling almost nothing: exactly 2 sales across 30 days
          if (dayOffset == 21 && t == 2 && !selectedProducts.contains(noodlesProduct)) {
            selectedProducts.add(noodlesProduct);
          }
          if (dayOffset == 6 && t == 3 && !selectedProducts.contains(chipsProduct)) {
            selectedProducts.add(chipsProduct);
          }

          while (selectedProducts.length < itemsCount) {
            final pick = regularProducts[random.nextInt(regularProducts.length)];
            if (!selectedProducts.contains(pick)) {
              selectedProducts.add(pick);
            }
          }

          double saleTotal = 0.0;
          final saleLineItems = <_SaleItemData>[];

          for (final prod in selectedProducts) {
            double qty = 1.0;
            if (prod.id == oilProduct.id && dayOffset <= 6) {
              // Oil trending up in quantity too over last 7 days
              qty = (1.0 + random.nextInt(3)).toDouble();
            } else if (prod.unit == 'kg' && (prod.name.contains('Rice') || prod.name.contains('Sugar'))) {
              qty = (1 + random.nextInt(3)).toDouble();
            } else {
              qty = (1 + random.nextInt(2)).toDouble();
            }

            final lineTotal = qty * prod.sellingPrice;
            saleTotal += lineTotal;
            saleLineItems.add(_SaleItemData(
              productId: prod.id,
              quantity: qty,
              unitPrice: prod.sellingPrice,
              unitCost: prod.costPrice,
            ));
          }

          final saleId = await db.into(db.sales).insert(
                SalesCompanion.insert(
                  createdAt: saleTimestamp,
                  totalAmount: saleTotal,
                  source: source,
                ),
              );

          currentDaySalesSum += saleTotal;

          for (final line in saleLineItems) {
            await db.into(db.saleItems).insert(
                  SaleItemsCompanion.insert(
                    saleId: saleId,
                    productId: line.productId,
                    quantity: line.quantity,
                    unitPrice: line.unitPrice,
                    unitCost: line.unitCost,
                  ),
                );

            final prod = productMap[line.productId]!;
            await db.into(db.stockMovements).insert(
                  StockMovementsCompanion.insert(
                    productId: line.productId,
                    type: 'sale',
                    quantityChange: -line.quantity,
                    stockAfter: (prod.stock - line.quantity).clamp(0.0, 999.0),
                    note: Value('Sale invoice #$saleId (${prod.name})'),
                    createdAt: saleTimestamp,
                  ),
                );
          }
        }

        if (dayOffset == 1) {
          yesterdayTotalSales = currentDaySalesSum;
        } else if (dayOffset == 0) {
          todayTotalSales = currentDaySalesSum;

          // Requirement: "Keep today's sales non-zero and slightly higher than yesterday."
          if (todayTotalSales <= yesterdayTotalSales || todayTotalSales == 0) {
            final differenceNeeded = (yesterdayTotalSales - todayTotalSales) + 80.0 + random.nextInt(50);
            final boostProduct = regularProducts[random.nextInt(regularProducts.length)];
            final boostQty = (differenceNeeded / boostProduct.sellingPrice).ceilToDouble();
            final boostTotal = boostQty * boostProduct.sellingPrice;

            final extraSaleTime = DateTime(
              today.year,
              today.month,
              today.day,
              18,
              30,
            );

            final extraSaleId = await db.into(db.sales).insert(
                  SalesCompanion.insert(
                    createdAt: extraSaleTime,
                    totalAmount: boostTotal,
                    source: 'voice',
                  ),
                );

            await db.into(db.saleItems).insert(
                  SaleItemsCompanion.insert(
                    saleId: extraSaleId,
                    productId: boostProduct.id,
                    quantity: boostQty,
                    unitPrice: boostProduct.sellingPrice,
                    unitCost: boostProduct.costPrice,
                  ),
                );

            await db.into(db.stockMovements).insert(
                  StockMovementsCompanion.insert(
                    productId: boostProduct.id,
                    type: 'sale',
                    quantityChange: -boostQty,
                    stockAfter: (boostProduct.stock - boostQty).clamp(0.0, 999.0),
                    note: Value('Sale invoice #$extraSaleId (${boostProduct.name})'),
                    createdAt: extraSaleTime,
                  ),
                );

            todayTotalSales += boostTotal;
          }
        }

        // 3. Add sample expenses for this day (rent share, electricity, transport, wages)
        // Daily rent share
        final rentShare = 360.0 + (random.nextInt(3) * 20.0);
        await db.into(db.expenses).insert(
              ExpensesCompanion.insert(
                date: DateTime(dayDate.year, dayDate.month, dayDate.day, 10, 0),
                category: 'Rent',
                amount: rentShare,
                note: const Value('Daily grocery store rent share'),
              ),
            );

        // Daily helper wages
        final helperWage = 450.0 + (random.nextInt(4) * 25.0);
        await db.into(db.expenses).insert(
              ExpensesCompanion.insert(
                date: DateTime(dayDate.year, dayDate.month, dayDate.day, 20, 30),
                category: 'Wages',
                amount: helperWage,
                note: const Value('Shop helper daily wage'),
              ),
            );

        // Periodic transport (wholesale market auto every 3 days)
        if (dayOffset % 3 == 0) {
          final transportAmt = 180.0 + (random.nextInt(5) * 30.0);
          await db.into(db.expenses).insert(
                ExpensesCompanion.insert(
                  date: DateTime(dayDate.year, dayDate.month, dayDate.day, 7, 30),
                  category: 'Transport',
                  amount: transportAmt,
                  note: const Value('Wholesale market goods transport tempo charge'),
                ),
              );
        }

        // Periodic electricity (weekly power and refrigerator share every 7 days)
        if (dayOffset % 7 == 0) {
          final electricAmt = 620.0 + (random.nextInt(6) * 35.0);
          await db.into(db.expenses).insert(
                ExpensesCompanion.insert(
                  date: DateTime(dayDate.year, dayDate.month, dayDate.day, 14, 0),
                  category: 'Electricity',
                  amount: electricAmt,
                  note: const Value('Weekly commercial electricity and deep freezer share'),
                ),
              );
        }
      }
    });
  }
}

class _SaleItemData {
  final int productId;
  final double quantity;
  final double unitPrice;
  final double unitCost;

  _SaleItemData({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
    required this.unitCost,
  });
}
