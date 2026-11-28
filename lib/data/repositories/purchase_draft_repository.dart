import 'package:drift/drift.dart';
import '../database/app_database.dart';

class PurchaseDraftRepository {
  final AppDatabase _db;

  PurchaseDraftRepository(this._db);

  Future<List<PurchaseDraft>> getAllDrafts() {
    return (_db.select(_db.purchaseDrafts)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Stream<List<PurchaseDraft>> watchAllDrafts() {
    return (_db.select(_db.purchaseDrafts)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<PurchaseDraft?> getDraftById(int id) {
    return (_db.select(_db.purchaseDrafts)
          ..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<PurchaseDraftItem>> getItemsForDraft(int draftId) {
    return (_db.select(_db.purchaseDraftItems)
          ..where((tbl) => tbl.draftId.equals(draftId)))
        .get();
  }

  Stream<List<PurchaseDraftItem>> watchItemsForDraft(int draftId) {
    return (_db.select(_db.purchaseDraftItems)
          ..where((tbl) => tbl.draftId.equals(draftId)))
        .watch();
  }

  Future<int> insertDraft({
    required String status,
    required List<({int productId, double quantity, double cost})> items,
  }) {
    return _db.transaction(() async {
      final draftId = await _db.into(_db.purchaseDrafts).insert(
        PurchaseDraftsCompanion.insert(
          createdAt: DateTime.now(),
          status: status,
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

  Future<void> updateDraftStatus(int draftId, String newStatus) async {
    await (_db.update(_db.purchaseDrafts)..where((tbl) => tbl.id.equals(draftId)))
        .write(PurchaseDraftsCompanion(status: Value(newStatus)));
  }

  Future<void> updateItemQuantity(int itemId, double newQuantity) async {
    await (_db.update(_db.purchaseDraftItems)
          ..where((tbl) => tbl.id.equals(itemId)))
        .write(PurchaseDraftItemsCompanion(quantity: Value(newQuantity)));
  }

  Future<void> deleteItem(int itemId) async {
    await (_db.delete(_db.purchaseDraftItems)
          ..where((tbl) => tbl.id.equals(itemId)))
        .go();
  }

  /// In one transaction, increments product stocks for each draft line,
  /// writes stock_movements of type 'purchase', and sets status 'received'.
  Future<void> markReceivedAtomic(int draftId) {
    return _db.transaction(() async {
      final draft = await getDraftById(draftId);
      if (draft == null) {
        throw StateError('Draft #$draftId not found');
      }

      final items = await getItemsForDraft(draftId);

      for (final item in items) {
        final product = await (_db.select(_db.products)
              ..where((tbl) => tbl.id.equals(item.productId)))
            .getSingle();

        final newStock = product.stock + item.quantity;

        // 1. Update product stock
        await (_db.update(_db.products)..where((tbl) => tbl.id.equals(item.productId)))
            .write(ProductsCompanion(stock: Value(newStock)));

        // 2. Insert stock movement of type 'purchase'
        await _db.into(_db.stockMovements).insert(
          StockMovementsCompanion.insert(
            productId: item.productId,
            type: 'purchase',
            quantityChange: item.quantity,
            stockAfter: newStock,
            note: Value('Restock simulation from Draft #$draftId'),
            createdAt: DateTime.now(),
          ),
        );
      }

      // 3. Mark draft as received
      await updateDraftStatus(draftId, 'received');
    });
  }
}
