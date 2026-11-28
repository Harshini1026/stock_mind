import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/data/database/database_seeder.dart';
import 'package:stock_mind/data/repositories/product_repository.dart';
import 'package:stock_mind/data/repositories/purchase_draft_repository.dart';
import 'package:stock_mind/data/repositories/sales_repository.dart';
import 'package:stock_mind/domain/services/analytics_service.dart';
import 'package:stock_mind/domain/services/purchase_draft_service.dart';
import 'package:stock_mind/domain/services/reorder_service.dart';

void main() {
  group('PurchaseDraftService Pure Dart & DB Tests', () {
    late AppDatabase db;
    late ProductRepository productRepo;
    late SalesRepository salesRepo;
    late PurchaseDraftRepository draftRepo;
    late PurchaseDraftService draftService;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      final seeder = DatabaseSeeder(db);
      await seeder.seedDeterministic();

      productRepo = ProductRepository(db);
      salesRepo = SalesRepository(db);
      draftRepo = PurchaseDraftRepository(db);

      const analyticsService = AnalyticsService();
      final reorderService = ReorderService(analyticsService: analyticsService);

      draftService = PurchaseDraftService(
        draftRepository: draftRepo,
        productRepository: productRepo,
        salesRepository: salesRepo,
        reorderService: reorderService,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('creates purchase draft from reorder suggestions with status draft', () async {
      final draftId = await draftService.createFromSuggestions();
      expect(draftId, isNotNull);

      final detail = await draftService.getDraftDetail(draftId!);
      expect(detail, isNotNull);
      expect(detail!.draft.status, equals('draft'));
      expect(detail.itemCount, greaterThan(0));
      expect(detail.totalEstimatedCost, greaterThan(0.0));
    });

    test('valid state transitions: draft -> approved -> received', () async {
      final draftId = await draftService.createFromSuggestions();
      expect(draftId, isNotNull);

      // 1. Approve draft
      await draftService.approve(draftId!);
      var draft = await draftRepo.getDraftById(draftId);
      expect(draft!.status, equals('approved'));

      // 2. Mark received
      await draftService.markReceived(draftId);
      draft = await draftRepo.getDraftById(draftId);
      expect(draft!.status, equals('received'));
    });

    test('valid state transitions: draft -> discarded', () async {
      final draftId = await draftService.createFromSuggestions();
      expect(draftId, isNotNull);

      await draftService.discard(draftId!);
      final draft = await draftRepo.getDraftById(draftId);
      expect(draft!.status, equals('discarded'));
    });

    test('invalid state transitions throw InvalidDraftStatusTransitionException', () async {
      final draftId = await draftService.createFromSuggestions();
      expect(draftId, isNotNull);

      // Cannot jump from draft to received directly
      expect(
        () => draftService.markReceived(draftId!),
        throwsA(isA<InvalidDraftStatusTransitionException>().having(
          (e) => e.toString(),
          'toString()',
          contains('cannot change from "draft" to "received"'),
        )),
      );

      // Approve draft
      await draftService.approve(draftId!);

      // Cannot discard an already approved draft
      expect(
        () => draftService.discard(draftId),
        throwsA(isA<InvalidDraftStatusTransitionException>().having(
          (e) => e.toString(),
          'toString()',
          contains('cannot change from "approved" to "discarded"'),
        )),
      );

      // Cannot re-approve an approved draft
      expect(
        () => draftService.approve(draftId),
        throwsA(isA<InvalidDraftStatusTransitionException>()),
      );

      // Mark received
      await draftService.markReceived(draftId);

      // Cannot approve or discard a received draft
      expect(
        () => draftService.approve(draftId),
        throwsA(isA<InvalidDraftStatusTransitionException>()),
      );
      expect(
        () => draftService.discard(draftId),
        throwsA(isA<InvalidDraftStatusTransitionException>()),
      );
    });

    test('editItemQuantity updates quantity or deletes line when quantity <= 0', () async {
      final draftId = await draftService.createFromSuggestions();
      expect(draftId, isNotNull);

      final items = await draftRepo.getItemsForDraft(draftId!);
      expect(items, isNotEmpty);

      final firstItem = items.first;

      // Update to positive quantity
      await draftService.editItemQuantity(firstItem.id, 50.0);
      var updatedItems = await draftRepo.getItemsForDraft(draftId);
      expect(updatedItems.firstWhere((i) => i.id == firstItem.id).quantity, equals(50.0));

      // Update to 0 deletes line
      await draftService.editItemQuantity(firstItem.id, 0.0);
      updatedItems = await draftRepo.getItemsForDraft(draftId);
      expect(updatedItems.any((i) => i.id == firstItem.id), isFalse);
    });

    test('markReceived increments product stock and logs stock movements atomically', () async {
      final draftId = await draftService.createFromSuggestions();
      expect(draftId, isNotNull);

      final items = await draftRepo.getItemsForDraft(draftId!);
      final firstItem = items.first;
      final initialProduct = await productRepo.getProductById(firstItem.productId);
      final initialStock = initialProduct!.stock;

      await draftService.approve(draftId);
      await draftService.markReceived(draftId);

      final updatedProduct = await productRepo.getProductById(firstItem.productId);
      expect(updatedProduct!.stock, equals(initialStock + firstItem.quantity));

      // Verify stock movement of type purchase
      final movements = await (db.select(db.stockMovements)
            ..where((tbl) => tbl.productId.equals(firstItem.productId)))
          .get();
      expect(
        movements.any((m) =>
            m.type == 'purchase' &&
            m.quantityChange == firstItem.quantity &&
            m.stockAfter == initialStock + firstItem.quantity),
        isTrue,
      );
    });
  });
}
