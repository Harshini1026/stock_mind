import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/data/database/database_seeder.dart';
import 'package:stock_mind/data/repositories/expense_repository.dart';
import 'package:stock_mind/data/repositories/product_repository.dart';
import 'package:stock_mind/data/repositories/sales_repository.dart';
import 'package:stock_mind/domain/assistant/engine/rule_based_assistant_engine.dart';
import 'package:stock_mind/domain/services/analytics_service.dart';
import 'package:stock_mind/domain/services/discount_service.dart';
import 'package:stock_mind/domain/services/reorder_service.dart';
import 'package:stock_mind/domain/services/suggestions_service.dart';
import 'package:stock_mind/domain/voice/voice_models.dart';

void main() {
  late AppDatabase db;
  late ProductRepository productRepo;
  late SalesRepository salesRepo;
  late ExpenseRepository expenseRepo;
  late RuleBasedAssistantEngine engine;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final seeder = DatabaseSeeder(db);
    await seeder.seedDeterministic();

    productRepo = ProductRepository(db);
    salesRepo = SalesRepository(db);
    expenseRepo = ExpenseRepository(db);

    const analyticsService = AnalyticsService();
    final reorderService = ReorderService(analyticsService: analyticsService);
    final discountService = DiscountService(analyticsService: analyticsService);
    final suggestionsService = SuggestionsService(
      analyticsService: analyticsService,
      reorderService: reorderService,
      discountService: discountService,
    );

    engine = RuleBasedAssistantEngine(
      productRepository: productRepo,
      salesRepository: salesRepo,
      expenseRepository: expenseRepo,
      analyticsService: analyticsService,
      reorderService: reorderService,
      suggestionsService: suggestionsService,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('RuleBasedAssistantEngine Confirmation & Atomic Action Tests', () {
    test(
      'recordSale asks confirmation, does NOT modify DB until confirmed, then updates stock atomically',
      () async {
        final sugarBefore = (await productRepo.getAllProducts()).firstWhere(
          (p) => p.name.contains('Sugar'),
        );
        final initialStock = sugarBefore.stock; // 85.0
        final salesCountBefore = await salesRepo.getSalesCount();

        // 1. Ask to sell 10 sugar
        final reply1 = await engine.handle(
          '10 sugar vitten',
          language: AppLanguage.english,
        );
        expect(reply1.kind, equals(ReplyKind.confirmation));
        expect(reply1.text, contains('Record sale of 10'));
        expect(reply1.actionButtons, isNotEmpty);

        // Verify DB was NOT modified yet!
        final sugarMid = await productRepo.getProductById(sugarBefore.id);
        expect(sugarMid!.stock, equals(initialStock));
        expect(await salesRepo.getSalesCount(), equals(salesCountBefore));

        // 2. Confirm with "aama"
        final reply2 = await engine.handle(
          'aama',
          language: AppLanguage.english,
        );
        expect(reply2.kind, equals(ReplyKind.success));
        expect(reply2.text, contains('Recorded sale of 10'));

        // Verify DB was updated atomically
        final sugarAfter = await productRepo.getProductById(sugarBefore.id);
        expect(sugarAfter!.stock, equals(initialStock - 10.0));
        expect(await salesRepo.getSalesCount(), equals(salesCountBefore + 1));

        // Check stock movement entry
        final movements = await db.select(db.stockMovements).get();
        final saleMovement = movements.last;
        expect(saleMovement.productId, equals(sugarBefore.id));
        expect(saleMovement.type, equals('sale'));
        expect(saleMovement.quantityChange, equals(-10.0));
        expect(saleMovement.stockAfter, equals(initialStock - 10.0));
      },
    );

    test('recordSale refuses when stock is insufficient', () async {
      // Rice initial stock is 140
      final reply = await engine.handle(
        '500 kg rice vitten',
        language: AppLanguage.english,
      );
      expect(reply.kind, equals(ReplyKind.error));
      expect(reply.text, contains('stock is only'));
      expect(engine.pendingAction, isNull);
    });

    test(
      'addStock asks confirmation, executes atomic stock increase on confirm',
      () async {
        final riceBefore = (await productRepo.getAllProducts()).firstWhere(
          (p) => p.name.contains('Rice'),
        );
        final initialStock = riceBefore.stock; // 140.0

        final reply1 = await engine.handle(
          'add 50 kg rice',
          language: AppLanguage.english,
        );
        expect(reply1.kind, equals(ReplyKind.confirmation));
        expect(reply1.text, contains('Add 50'));

        final reply2 = await engine.handle(
          'aama',
          language: AppLanguage.english,
        );
        expect(reply2.kind, equals(ReplyKind.success));
        expect(reply2.text, contains('Added 50'));

        final riceAfter = await productRepo.getProductById(riceBefore.id);
        expect(riceAfter!.stock, equals(initialStock + 50.0));
      },
    );

    test('canceling a pending action preserves original state', () async {
      final oilBefore = (await productRepo.getAllProducts()).firstWhere(
        (p) => p.name.contains('Sunflower Oil'),
      );
      final initialStock = oilBefore.stock;

      await engine.handle(
        'oil 20 litre vandhuchu',
        language: AppLanguage.english,
      );
      expect(engine.pendingAction, isNotNull);

      final replyCancel = await engine.handle(
        'venaam',
        language: AppLanguage.english,
      );
      expect(replyCancel.kind, equals(ReplyKind.info));
      expect(replyCancel.text, contains('Action cancelled'));
      expect(engine.pendingAction, isNull);

      final oilAfter = await productRepo.getProductById(oilBefore.id);
      expect(oilAfter!.stock, equals(initialStock));
    });

    test(
      'createPurchaseDraft creates draft, prompts for approval, and approves on yes',
      () async {
        final draftsBefore = await db.select(db.purchaseDrafts).get();
        final draftCountBefore = draftsBefore.length;

        final reply = await engine.handle(
          'purchase draft ready pannu',
          language: AppLanguage.english,
        );
        expect(reply.kind, equals(ReplyKind.confirmation));
        expect(reply.text, contains('Draft ready'));
        expect(reply.text, contains('Approve now?'));

        final draftsAfter = await db.select(db.purchaseDrafts).get();
        expect(draftsAfter.length, equals(draftCountBefore + 1));
        final createdDraft = draftsAfter.last;
        expect(createdDraft.status, equals('draft'));

        // Confirm approval
        final confirmReply = await engine.handle(
          'aama',
          language: AppLanguage.english,
        );
        expect(confirmReply.kind, equals(ReplyKind.success));
        expect(
          confirmReply.text,
          contains('approved! View it in the Orders tab'),
        );

        final draftApproved = await (db.select(
          db.purchaseDrafts,
        )..where((t) => t.id.equals(createdDraft.id))).getSingle();
        expect(draftApproved.status, equals('approved'));
      },
    );

    test('createPurchaseDraft leaves draft on no', () async {
      final reply = await engine.handle(
        'draft create pannu',
        language: AppLanguage.english,
      );
      expect(reply.kind, equals(ReplyKind.confirmation));

      final rejectReply = await engine.handle(
        'vendaam',
        language: AppLanguage.english,
      );
      expect(rejectReply.kind, equals(ReplyKind.info));
      expect(rejectReply.text, contains('saved as draft'));
    });

    test('approveDraft and discardDraft flow', () async {
      // First create a draft
      await engine.handle('generate draft', language: AppLanguage.english);
      await engine.handle('no', language: AppLanguage.english);

      // Now approve via approveDraft intent
      final approvePrompt = await engine.handle(
        'draft approve pannu',
        language: AppLanguage.english,
      );
      expect(approvePrompt.kind, equals(ReplyKind.confirmation));
      expect(approvePrompt.text, contains('Approve Draft'));

      final approveConfirm = await engine.handle(
        'yes',
        language: AppLanguage.english,
      );
      expect(approveConfirm.kind, equals(ReplyKind.success));
      expect(approveConfirm.text, contains('approved!'));
    });

    test(
      'createBill emits navigation event with optional prefilled items',
      () async {
        final replyEmpty = await engine.handle(
          'bill podu',
          language: AppLanguage.english,
        );
        expect(replyEmpty.kind, equals(ReplyKind.success));
        expect(replyEmpty.text, equals('Opening billing screen.'));
        expect(replyEmpty.navigationEvent, isNotNull);
        expect(replyEmpty.navigationEvent!.target, equals('billing'));
        expect(replyEmpty.navigationEvent!.args, isNull);

        final replyWithItems = await engine.handle(
          '2 sugar 1 oil bill podu',
          language: AppLanguage.english,
        );
        expect(replyWithItems.kind, equals(ReplyKind.success));
        expect(replyWithItems.navigationEvent, isNotNull);
        expect(replyWithItems.navigationEvent!.target, equals('billing'));
        final items = replyWithItems.navigationEvent!.args as List;
        expect(items, isNotEmpty);
      },
    );
  });

  group('RuleBasedAssistantEngine Queries & Reports Tests', () {
    test('handles todaySales query', () async {
      final reply = await engine.handle(
        'innaiku evlo sales aachu',
        language: AppLanguage.english,
      );
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('sales'));
      expect(reply.spokenText, isNotEmpty);
    });

    test('handles monthlyProfit query', () async {
      final reply = await engine.handle(
        'indha maasam laabam evlo',
        language: AppLanguage.english,
      );
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('profit'));
    });

    test('handles lowStock query', () async {
      final reply = await engine.handle(
        'low stock items',
        language: AppLanguage.english,
      );
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('low on stock'));
    });

    test('handles whatToOrder query', () async {
      final reply = await engine.handle(
        'what to order',
        language: AppLanguage.english,
      );
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('Items to order'));
    });

    test('handles productStock query', () async {
      final reply = await engine.handle(
        'sugar evlo irukku',
        language: AppLanguage.english,
      );
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('stock'));
      expect(reply.text, contains('White Refined Sugar'));
    });

    test('handles help query', () async {
      final reply = await engine.handle('help', language: AppLanguage.english);
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.suggestedChips, isNotEmpty);
    });

    test('handles unknown query gracefully', () async {
      final reply = await engine.handle(
        'cricket score enna',
        language: AppLanguage.english,
      );
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('understand'));
    });
  });

  group('Multilingual Bilingual Queries Tests', () {
    test('same query produces same kind and data in both languages', () async {
      final replyEn = await engine.handle(
        'today sales',
        language: AppLanguage.english,
      );
      final replyTa = await engine.handle(
        'today sales',
        language: AppLanguage.tamil,
      );

      expect(replyEn.kind, equals(ReplyKind.info));
      expect(replyTa.kind, equals(ReplyKind.info));

      // English text contains English words
      expect(replyEn.text, contains("Today's sales"));
      expect(replyEn.text.contains(RegExp(r'[\u0B80-\u0BFF]')), isFalse);

      // Tamil text contains Tamil script
      expect(replyTa.text, contains('விற்பனை'));
      expect(replyTa.text.contains(RegExp(r'[\u0B80-\u0BFF]')), isTrue);

      // Numbers are identical across both
      final enNums = RegExp(
        r'\d+',
      ).allMatches(replyEn.text).map((m) => m.group(0)).toList();
      final taNums = RegExp(
        r'\d+',
      ).allMatches(replyTa.text).map((m) => m.group(0)).toList();

      expect(taNums, equals(enNums));
    });

    test(
      'action confirmation produces localized buttons and prompts across languages',
      () async {
        // 1. English confirmation
        final confirmEn = await engine.handle(
          '10 sugar sold',
          language: AppLanguage.english,
        );
        expect(confirmEn.kind, equals(ReplyKind.confirmation));
        expect(confirmEn.actionButtons.first.label, equals('Yes'));
        expect(confirmEn.text, contains('Record sale of 10'));

        // Cancel it
        await engine.handle('cancel', language: AppLanguage.english);

        // 2. Tamil confirmation
        final confirmTa = await engine.handle(
          '10 sugar sold',
          language: AppLanguage.tamil,
        );
        expect(confirmTa.kind, equals(ReplyKind.confirmation));
        expect(confirmTa.actionButtons.first.label, equals('ஆம்'));
        expect(confirmTa.text, contains('விற்பனை பதிவு செய்யவா?'));

        // Cancel it
        await engine.handle('cancel', language: AppLanguage.tamil);
      },
    );
  });
}
