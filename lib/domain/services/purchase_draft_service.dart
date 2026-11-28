import '../../data/database/app_database.dart';
import '../../data/repositories/product_repository.dart';
import '../../data/repositories/purchase_draft_repository.dart';
import '../../data/repositories/sales_repository.dart';
import 'reorder_service.dart';

class InvalidDraftStatusTransitionException implements Exception {
  final String fromStatus;
  final String toStatus;

  const InvalidDraftStatusTransitionException(this.fromStatus, this.toStatus);

  @override
  String toString() =>
      'Invalid draft status transition: cannot change from "$fromStatus" to "$toStatus"';
}

class PurchaseDraftItemDetail {
  final PurchaseDraftItem item;
  final Product product;
  final double dailyAverageSales;
  final int deliveryDays;
  final String suggestionReason;

  const PurchaseDraftItemDetail({
    required this.item,
    required this.product,
    required this.dailyAverageSales,
    required this.deliveryDays,
    required this.suggestionReason,
  });

  double get lineTotal => item.quantity * item.unitCost;
}

class PurchaseDraftWithItems {
  final PurchaseDraft draft;
  final List<PurchaseDraftItemDetail> items;

  const PurchaseDraftWithItems({
    required this.draft,
    required this.items,
  });

  double get totalEstimatedCost =>
      items.fold(0.0, (sum, item) => sum + item.lineTotal);
  int get itemCount => items.length;
}

class PurchaseDraftService {
  final PurchaseDraftRepository _draftRepo;
  final ProductRepository _productRepo;
  final SalesRepository _salesRepo;
  final ReorderService reorderService;

  PurchaseDraftService({
    required PurchaseDraftRepository draftRepository,
    required ProductRepository productRepository,
    required SalesRepository salesRepository,
    required this.reorderService,
  })  : _draftRepo = draftRepository,
        _productRepo = productRepository,
        _salesRepo = salesRepository;

  /// Creates a draft purchase order from low-stock reorder suggestions.
  /// Returns draftId, or null if nothing needs ordering.
  Future<int?> createFromSuggestions({DateTime? now}) async {
    final products = await _productRepo.getAllProducts();
    final sales = await _salesRepo.getAllSales();
    final saleItems = await _salesRepo.getAllSaleItems();
    final effectiveNow = now ?? DateTime.now();

    final batch = reorderService.suggestOrders(
      products,
      saleItems,
      sales,
      effectiveNow,
    );

    if (batch.items.isEmpty) {
      return null;
    }

    final items = batch.items
        .map((s) => (
              productId: s.product.id,
              quantity: s.suggestedQuantity.toDouble(),
              cost: s.product.costPrice,
            ))
        .toList();

    return _draftRepo.insertDraft(
      status: 'draft',
      items: items,
    );
  }

  /// Edits quantity of a draft line. If quantity <= 0, removes the line.
  Future<void> editItemQuantity(int itemId, double newQuantity) async {
    if (newQuantity <= 0) {
      await _draftRepo.deleteItem(itemId);
    } else {
      await _draftRepo.updateItemQuantity(itemId, newQuantity);
    }
  }

  /// Removes an item line from a draft.
  Future<void> removeItem(int itemId) async {
    await _draftRepo.deleteItem(itemId);
  }

  /// Approves a draft. Status transition: 'draft' -> 'approved'.
  /// Throws InvalidDraftStatusTransitionException if not in 'draft' status.
  Future<void> approve(int draftId) async {
    final draft = await _draftRepo.getDraftById(draftId);
    if (draft == null) {
      throw StateError('Draft #$draftId not found');
    }

    if (draft.status != 'draft') {
      throw InvalidDraftStatusTransitionException(draft.status, 'approved');
    }

    await _draftRepo.updateDraftStatus(draftId, 'approved');
  }

  /// Discards a draft. Status transition: 'draft' -> 'discarded'.
  /// Throws InvalidDraftStatusTransitionException if not in 'draft' status.
  Future<void> discard(int draftId) async {
    final draft = await _draftRepo.getDraftById(draftId);
    if (draft == null) {
      throw StateError('Draft #$draftId not found');
    }

    if (draft.status != 'draft') {
      throw InvalidDraftStatusTransitionException(draft.status, 'discarded');
    }

    await _draftRepo.updateDraftStatus(draftId, 'discarded');
  }

  /// Marks an approved draft as received. In one transaction, increments product stock,
  /// writes stock_movements of type 'purchase', and updates status to 'received'.
  /// Throws InvalidDraftStatusTransitionException if not in 'approved' status.
  Future<void> markReceived(int draftId) async {
    final draft = await _draftRepo.getDraftById(draftId);
    if (draft == null) {
      throw StateError('Draft #$draftId not found');
    }

    if (draft.status != 'approved') {
      throw InvalidDraftStatusTransitionException(draft.status, 'received');
    }

    await _draftRepo.markReceivedAtomic(draftId);
  }

  /// Loads full details of a draft with items, products, and reorder reasons.
  Future<PurchaseDraftWithItems?> getDraftDetail(int draftId) async {
    final draft = await _draftRepo.getDraftById(draftId);
    if (draft == null) return null;

    final items = await _draftRepo.getItemsForDraft(draftId);
    final products = await _productRepo.getAllProducts();
    final productMap = {for (final p in products) p.id: p};

    final sales = await _salesRepo.getAllSales();
    final saleItems = await _salesRepo.getAllSaleItems();
    final batch = reorderService.suggestOrders(
      products,
      saleItems,
      sales,
      DateTime.now(),
    );
    final suggestionMap = {for (final s in batch.items) s.product.id: s};

    final detailItems = <PurchaseDraftItemDetail>[];
    for (final item in items) {
      final product = productMap[item.productId];
      if (product == null) continue;

      final suggestion = suggestionMap[item.productId];
      detailItems.add(
        PurchaseDraftItemDetail(
          item: item,
          product: product,
          dailyAverageSales: suggestion?.averageDailySales ?? 0.0,
          deliveryDays: product.supplierDeliveryDays,
          suggestionReason: suggestion?.explanation ??
              'Stock: ${product.stock} ${product.unit}, Safety: ${product.safetyStock}',
        ),
      );
    }

    return PurchaseDraftWithItems(
      draft: draft,
      items: detailItems,
    );
  }
}
