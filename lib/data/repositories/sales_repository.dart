import 'package:drift/drift.dart';
import '../database/app_database.dart';

class SalesRepository {
  final AppDatabase _db;

  SalesRepository(this._db);

  Future<List<Sale>> getAllSales() => _db.select(_db.sales).get();

  Stream<List<Sale>> watchAllSales() => _db.select(_db.sales).watch();

  Future<Sale?> getSaleById(int id) {
    return (_db.select(_db.sales)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  }

  Future<List<SaleItem>> getItemsForSale(int saleId) {
    return (_db.select(_db.saleItems)..where((tbl) => tbl.saleId.equals(saleId))).get();
  }

  Stream<List<SaleItem>> watchAllSaleItems() => _db.select(_db.saleItems).watch();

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
