import 'package:drift/drift.dart';
import '../database/app_database.dart';

class ProductRepository {
  final AppDatabase _db;

  ProductRepository(this._db);

  Future<List<Product>> getAllProducts() => _db.select(_db.products).get();

  Stream<List<Product>> watchAllProducts() => _db.select(_db.products).watch();

  Future<Product?> getProductById(int id) {
    return (_db.select(_db.products)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  }

  Future<int> insertProduct(ProductsCompanion product) {
    return _db.into(_db.products).insert(product);
  }

  Future<bool> updateProduct(Product product) {
    return _db.update(_db.products).replace(product);
  }

  /// Adjust stock atomically in a transaction and record a stock_movements ledger entry.
  Future<void> adjustStock({
    required int productId,
    required double newStock,
    required double quantityChange,
    required String movementType, // 'purchase', 'manual'
    required String note,
  }) {
    return _db.transaction(() async {
      await (_db.update(_db.products)..where((tbl) => tbl.id.equals(productId))).write(
        ProductsCompanion(stock: Value(newStock)),
      );

      await _db.into(_db.stockMovements).insert(
            StockMovementsCompanion.insert(
              productId: productId,
              type: movementType,
              quantityChange: quantityChange,
              stockAfter: newStock,
              note: Value(note),
              createdAt: DateTime.now(),
            ),
          );
    });
  }

  /// Insert new product and write an opening stock movement if stock > 0.
  Future<int> addProductWithOpeningStock({
    required ProductsCompanion product,
    String? note,
  }) {
    return _db.transaction(() async {
      final productId = await _db.into(_db.products).insert(product);
      final openingStock = product.stock.value;
      if (openingStock > 0) {
        await _db.into(_db.stockMovements).insert(
              StockMovementsCompanion.insert(
                productId: productId,
                type: 'manual',
                quantityChange: openingStock,
                stockAfter: openingStock,
                note: Value(note ?? 'Opening stock count'),
                createdAt: DateTime.now(),
              ),
            );
      }
      return productId;
    });
  }

  Future<int> getProductCount() async {
    final countExp = _db.products.id.count();
    final query = _db.selectOnly(_db.products)..addColumns([countExp]);
    final result = await query.map((row) => row.read(countExp)).getSingle();
    return result ?? 0;
  }

  Stream<int> watchProductCount() {
    final countExp = _db.products.id.count();
    final query = _db.selectOnly(_db.products)..addColumns([countExp]);
    return query.map((row) => row.read(countExp) ?? 0).watchSingle();
  }

  Future<List<Product>> getLowStockProducts() {
    return (_db.select(_db.products)
          ..where((tbl) => tbl.stock.isSmallerOrEqual(tbl.safetyStock)))
        .get();
  }

  Stream<List<Product>> watchLowStockProducts() {
    return (_db.select(_db.products)
          ..where((tbl) => tbl.stock.isSmallerOrEqual(tbl.safetyStock)))
        .watch();
  }

  Future<List<Product>> getExpiringProducts(int withinDays) {
    final threshold = DateTime.now().add(Duration(days: withinDays));
    return (_db.select(_db.products)
          ..where((tbl) =>
              tbl.expiryDate.isNotNull() &
              tbl.expiryDate.isSmallerOrEqualValue(threshold)))
        .get();
  }
}
