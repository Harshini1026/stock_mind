import 'package:drift/drift.dart';
import '../../domain/billing/cart_models.dart';
import '../database/app_database.dart';

class SalesRepository {
  final AppDatabase _db;

  SalesRepository(this._db);

  AppDatabase get db => _db;

  Future<List<Sale>> getAllSales() => _db.select(_db.sales).get();

  Stream<List<Sale>> watchAllSales() => _db.select(_db.sales).watch();

  Future<Sale?> getSaleById(int id) {
    return (_db.select(_db.sales)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  }

  Future<List<SaleItem>> getItemsForSale(int saleId) {
    return (_db.select(_db.saleItems)..where((tbl) => tbl.saleId.equals(saleId))).get();
  }

  Stream<List<SaleItem>> watchAllSaleItems() => _db.select(_db.saleItems).watch();

  Future<List<SaleItem>> getAllSaleItems() => _db.select(_db.saleItems).get();

  Stream<List<SaleItem>> watchTodaySaleItems() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

    final query = _db.select(_db.saleItems).join([
      innerJoin(_db.sales, _db.sales.id.equalsExp(_db.saleItems.saleId)),
    ])..where(_db.sales.createdAt.isBiggerOrEqualValue(startOfDay) &
              _db.sales.createdAt.isSmallerOrEqualValue(endOfDay));

    return query.watch().map((rows) => rows.map((r) => r.readTable(_db.saleItems)).toList());
  }

  Stream<List<Sale>> watchRecentSales({int limit = 10}) {
    return (_db.select(_db.sales)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .watch();
  }

  /// Retrieves paginated sales ordered by newest first.
  Future<List<Sale>> getSalesPaged({int limit = 30, int offset = 0}) {
    return (_db.select(_db.sales)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit, offset: offset))
        .get();
  }

  Future<int> insertSale({
    required SalesCompanion sale,
    required List<SaleItemsCompanion> items,
  }) {
    return _db.transaction(() async {
      final saleId = await _db.into(_db.sales).insert(sale);
      for (final item in items) {
        await _db.into(_db.saleItems).insert(
              item.copyWith(saleId: Value(saleId)),
            );
      }
      return saleId;
    });
  }

  /// Atomically records a sale, decreases product stock, and writes a stock movement.
  Future<void> recordSaleAtomic({
    required int productId,
    required double quantity,
    required double unitPrice,
    required double unitCost,
    String source = 'voice',
  }) {
    return _db.transaction(() async {
      final product = await (_db.select(_db.products)..where((tbl) => tbl.id.equals(productId))).getSingle();
      if (product.stock < quantity) {
        throw StateError('Insufficient stock: available ${product.stock}, requested $quantity');
      }

      final newStock = product.stock - quantity;

      await (_db.update(_db.products)..where((tbl) => tbl.id.equals(productId))).write(
        ProductsCompanion(stock: Value(newStock)),
      );

      final saleId = await _db.into(_db.sales).insert(
        SalesCompanion.insert(
          createdAt: DateTime.now(),
          totalAmount: unitPrice * quantity,
          source: source,
        ),
      );

      await _db.into(_db.saleItems).insert(
        SaleItemsCompanion.insert(
          saleId: saleId,
          productId: productId,
          quantity: quantity,
          unitPrice: unitPrice,
          unitCost: unitCost,
        ),
      );

      await _db.into(_db.stockMovements).insert(
        StockMovementsCompanion.insert(
          productId: productId,
          type: 'sale',
          quantityChange: -quantity,
          stockAfter: newStock,
          note: const Value('Voice sale recorded'),
          createdAt: DateTime.now(),
        ),
      );
    });
  }

  /// Atomically records a full multi-item bill sale:
  /// 1. Validates all line items against current stock (throws StateError if insufficient).
  /// 2. Inserts sales record with paymentMode and source.
  /// 3. For each line: decrements product stock, inserts sale_items, inserts stock_movements.
  /// 4. Returns BillCheckoutResult with new stocks and IDs.
  /// If any line fails, the entire transaction rolls back.
  Future<BillCheckoutResult> recordBillSaleAtomic({
    required List<CartItem> items,
    required double totalAmount,
    required String paymentMode,
    String source = 'manual',
  }) {
    return _db.transaction(() async {
      if (items.isEmpty) {
        throw StateError('Cannot checkout an empty bill');
      }

      // Pre-check all stock to ensure full consistency before mutation
      for (final item in items) {
        final p = await (_db.select(_db.products)..where((tbl) => tbl.id.equals(item.product.id))).getSingle();
        if (p.stock < item.quantity) {
          throw StateError('${p.name}-la ${p.stock.toInt()} dhaan irukku');
        }
      }

      final saleId = await _db.into(_db.sales).insert(
        SalesCompanion.insert(
          createdAt: DateTime.now(),
          totalAmount: totalAmount,
          source: source,
          paymentMode: Value(paymentMode),
        ),
      );

      final newStockMap = <int, double>{};
      double totalProfit = 0.0;

      for (final item in items) {
        final p = await (_db.select(_db.products)..where((tbl) => tbl.id.equals(item.product.id))).getSingle();
        final newStock = p.stock - item.quantity;
        newStockMap[p.id] = newStock;
        totalProfit += item.estimatedProfit;

        // Decrement stock
        await (_db.update(_db.products)..where((tbl) => tbl.id.equals(p.id))).write(
          ProductsCompanion(stock: Value(newStock)),
        );

        // Record sale item
        await _db.into(_db.saleItems).insert(
          SaleItemsCompanion.insert(
            saleId: saleId,
            productId: p.id,
            quantity: item.quantity,
            unitPrice: item.unitPrice,
            unitCost: item.unitCost,
          ),
        );

        // Record stock movement
        await _db.into(_db.stockMovements).insert(
          StockMovementsCompanion.insert(
            productId: p.id,
            type: 'sale',
            quantityChange: -item.quantity,
            stockAfter: newStock,
            note: Value('Bill #$saleId ($paymentMode, $source)'),
            createdAt: DateTime.now(),
          ),
        );
      }

      return BillCheckoutResult(
        saleId: saleId,
        items: items,
        totalAmount: totalAmount,
        estimatedProfit: totalProfit,
        paymentMode: paymentMode,
        newStockMap: newStockMap,
      );
    });
  }

  /// Atomically creates a purchase draft with suggested items.
  Future<int> createPurchaseDraftAtomic({
    required List<({int productId, double quantity, double cost})> items,
  }) {
    return _db.transaction(() async {
      final draftId = await _db.into(_db.purchaseDrafts).insert(
        PurchaseDraftsCompanion.insert(
          createdAt: DateTime.now(),
          status: 'draft',
        ),
      );

      for (final item in items) {
        await _db.into(_db.purchaseDraftItems).insert(
          PurchaseDraftItemsCompanion.insert(
            draftId: draftId,
            productId: item.productId,
            quantity: item.quantity,
            unitCost: item.cost,
          ),
        );
      }

      return draftId;
    });
  }

  Future<int> getSalesCount() async {
    final countExp = _db.sales.id.count();
    final query = _db.selectOnly(_db.sales)..addColumns([countExp]);
    final result = await query.map((row) => row.read(countExp)).getSingle();
    return result ?? 0;
  }

  Stream<int> watchSalesCount() {
    final countExp = _db.sales.id.count();
    final query = _db.selectOnly(_db.sales)..addColumns([countExp]);
    return query.map((row) => row.read(countExp) ?? 0).watchSingle();
  }

  Future<double> getTodaySalesTotal() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

    final sumExp = _db.sales.totalAmount.sum();
    final query = _db.selectOnly(_db.sales)
      ..addColumns([sumExp])
      ..where(_db.sales.createdAt.isBiggerOrEqualValue(startOfDay) &
          _db.sales.createdAt.isSmallerOrEqualValue(endOfDay));

    final result = await query.map((row) => row.read(sumExp)).getSingle();
    return result ?? 0.0;
  }

  Stream<double> watchTodaySalesTotal() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

    final sumExp = _db.sales.totalAmount.sum();
    final query = _db.selectOnly(_db.sales)
      ..addColumns([sumExp])
      ..where(_db.sales.createdAt.isBiggerOrEqualValue(startOfDay) &
          _db.sales.createdAt.isSmallerOrEqualValue(endOfDay));

    return query.map((row) => row.read(sumExp) ?? 0.0).watchSingle();
  }
}
