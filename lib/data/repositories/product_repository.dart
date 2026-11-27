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
