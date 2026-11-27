import 'package:drift/drift.dart';
import '../database/app_database.dart';

class StockMovementRepository {
  final AppDatabase _db;

  StockMovementRepository(this._db);

  Future<List<StockMovement>> getAllMovements() => _db.select(_db.stockMovements).get();

  Future<List<StockMovement>> getMovementsForProduct(int productId) {
    return (_db.select(_db.stockMovements)
          ..where((tbl) => tbl.productId.equals(productId))
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.createdAt),
            (tbl) => OrderingTerm.desc(tbl.id),
          ]))
        .get();
  }

  Stream<List<StockMovement>> watchMovementsForProduct(int productId) {
    return (_db.select(_db.stockMovements)
          ..where((tbl) => tbl.productId.equals(productId))
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.createdAt),
            (tbl) => OrderingTerm.desc(tbl.id),
          ]))
        .watch();
  }

  Future<int> insertMovement(StockMovementsCompanion movement) {
    return _db.into(_db.stockMovements).insert(movement);
  }

  Stream<List<StockMovement>> watchRecentMovements({int limit = 20}) {
    return (_db.select(_db.stockMovements)
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.createdAt),
            (tbl) => OrderingTerm.desc(tbl.id),
          ])
          ..limit(limit))
        .watch();
  }

  Future<int> getMovementsCount() async {
    final countExp = _db.stockMovements.id.count();
    final query = _db.selectOnly(_db.stockMovements)..addColumns([countExp]);
    final result = await query.map((row) => row.read(countExp)).getSingle();
    return result ?? 0;
  }
}
