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
    test('recordSale asks confirmation, does NOT modify DB until confirmed, then updates stock atomically', () async {
      final sugarBefore = (await productRepo.getAllProducts()).firstWhere((p) => p.name.contains('Sugar'));
      final initialStock = sugarBefore.stock; // 85.0
      final salesCountBefore = await salesRepo.getSalesCount();

      // 1. Ask to sell 10 sugar
      final reply1 = await engine.handle('10 sugar vitten', language: VoiceLanguage.englishTanglish);
      expect(reply1.kind, equals(ReplyKind.confirmation));
      expect(reply1.text, contains('sale record pannava'));
      expect(reply1.actionButtons, isNotEmpty);

      // Verify DB was NOT modified yet!
      final sugarMid = await productRepo.getProductById(sugarBefore.id);
      expect(sugarMid!.stock, equals(initialStock));
      expect(await salesRepo.getSalesCount(), equals(salesCountBefore));

      // 2. Confirm with "aama"
      final reply2 = await engine.handle('aama', language: VoiceLanguage.englishTanglish);
      expect(reply2.kind, equals(ReplyKind.success));
      expect(reply2.text, contains('sale record aayiduchu'));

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
    });

    test('recordSale refuses when stock is insufficient', () async {
      // Rice initial stock is 140
      final reply = await engine.handle('500 kg rice vitten', language: VoiceLanguage.englishTanglish);
      expect(reply.kind, equals(ReplyKind.error));
      expect(reply.text, contains('sell panna mudiyadhu'));
      expect(engine.pendingAction, isNull);
    });

    test('addStock asks confirmation, executes atomic stock increase on confirm', () async {
      final riceBefore = (await productRepo.getAllProducts()).firstWhere((p) => p.name.contains('Rice'));
      final initialStock = riceBefore.stock; // 140.0

      final reply1 = await engine.handle('add 50 kg rice', language: VoiceLanguage.englishTanglish);
      expect(reply1.kind, equals(ReplyKind.confirmation));
      expect(reply1.text, contains('stock add pannava'));

      final reply2 = await engine.handle('aama', language: VoiceLanguage.englishTanglish);
      expect(reply2.kind, equals(ReplyKind.success));
      expect(reply2.text, contains('stock serthachu'));

      final riceAfter = await productRepo.getProductById(riceBefore.id);
      expect(riceAfter!.stock, equals(initialStock + 50.0));
    });

    test('canceling a pending action preserves original state', () async {
      final oilBefore = (await productRepo.getAllProducts()).firstWhere((p) => p.name.contains('Sunflower Oil'));
      final initialStock = oilBefore.stock;

      await engine.handle('oil 20 litre vandhuchu', language: VoiceLanguage.englishTanglish);
      expect(engine.pendingAction, isNotNull);

      final replyCancel = await engine.handle('venaam', language: VoiceLanguage.englishTanglish);
      expect(replyCancel.kind, equals(ReplyKind.info));
      expect(replyCancel.text, contains('cancel panniten'));
      expect(engine.pendingAction, isNull);

      final oilAfter = await productRepo.getProductById(oilBefore.id);
      expect(oilAfter!.stock, equals(initialStock));
    });

    test('createPurchaseDraft creates draft, prompts for approval, and approves on yes', () async {
      final draftsBefore = await db.select(db.purchaseDrafts).get();
      final draftCountBefore = draftsBefore.length;

      final reply = await engine.handle('purchase draft ready pannu', language: VoiceLanguage.englishTanglish);
      expect(reply.kind, equals(ReplyKind.confirmation));
      expect(reply.text, contains('draft ready'));
      expect(reply.text, contains('Approve pannava?'));

      final draftsAfter = await db.select(db.purchaseDrafts).get();
      expect(draftsAfter.length, equals(draftCountBefore + 1));
      final createdDraft = draftsAfter.last;
      expect(createdDraft.status, equals('draft'));

      // Confirm approval
      final confirmReply = await engine.handle('aama', language: VoiceLanguage.englishTanglish);
      expect(confirmReply.kind, equals(ReplyKind.success));
      expect(confirmReply.text, contains('approved! Orders tab-la paakkalam'));

      final draftApproved = await (db.select(db.purchaseDrafts)..where((t) => t.id.equals(createdDraft.id))).getSingle();
      expect(draftApproved.status, equals('approved'));
    });

    test('createPurchaseDraft leaves draft on no', () async {
      final reply = await engine.handle('draft create pannu', language: VoiceLanguage.englishTanglish);
      expect(reply.kind, equals(ReplyKind.confirmation));

      final rejectReply = await engine.handle('vendaam', language: VoiceLanguage.englishTanglish);
      expect(rejectReply.kind, equals(ReplyKind.info));
      expect(rejectReply.text, contains('draft save pannitten'));
    });

    test('approveDraft and discardDraft flow', () async {
      // First create a draft
      await engine.handle('generate draft', language: VoiceLanguage.englishTanglish);
      await engine.handle('no', language: VoiceLanguage.englishTanglish);

      // Now approve via approveDraft intent
      final approvePrompt = await engine.handle('draft approve pannu', language: VoiceLanguage.englishTanglish);
      expect(approvePrompt.kind, equals(ReplyKind.confirmation));
      expect(approvePrompt.text, contains('approve pannava?'));

      final approveConfirm = await engine.handle('yes', language: VoiceLanguage.englishTanglish);
      expect(approveConfirm.kind, equals(ReplyKind.success));
      expect(approveConfirm.text, contains('approved!'));
    });

    test('createBill emits navigation event with optional prefilled items', () async {
      final replyEmpty = await engine.handle('bill podu', language: VoiceLanguage.englishTanglish);
      expect(replyEmpty.kind, equals(ReplyKind.success));
      expect(replyEmpty.text, equals('Billing screen open panren.'));
      expect(replyEmpty.navigationEvent, isNotNull);
      expect(replyEmpty.navigationEvent!.target, equals('billing'));
      expect(replyEmpty.navigationEvent!.args, isNull);

      final replyWithItems = await engine.handle('2 sugar 1 oil bill podu', language: VoiceLanguage.englishTanglish);
      expect(replyWithItems.kind, equals(ReplyKind.success));
      expect(replyWithItems.navigationEvent, isNotNull);
      expect(replyWithItems.navigationEvent!.target, equals('billing'));
      final items = replyWithItems.navigationEvent!.args as List;
      expect(items, isNotEmpty);
    });
  });

  group('RuleBasedAssistantEngine Queries & Reports Tests', () {
    test('handles todaySales query', () async {
      final reply = await engine.handle('innaiku evlo sales aachu', language: VoiceLanguage.englishTanglish);
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('sales'));
      expect(reply.spokenText, isNotEmpty);
    });

    test('handles monthlyProfit query', () async {
      final reply = await engine.handle('indha maasam laabam evlo', language: VoiceLanguage.englishTanglish);
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('profit'));
    });

    test('handles lowStock query', () async {
      final reply = await engine.handle('low stock items', language: VoiceLanguage.englishTanglish);
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('low stock'));
    });

    test('handles whatToOrder query', () async {
      final reply = await engine.handle('what to order', language: VoiceLanguage.englishTanglish);
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('Order panna vendiya'));
    });

    test('handles productStock query', () async {
      final reply = await engine.handle('sugar evlo irukku', language: VoiceLanguage.englishTanglish);
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('stock'));
      expect(reply.text, contains('White Refined Sugar'));
    });

    test('handles help query', () async {
      final reply = await engine.handle('help', language: VoiceLanguage.englishTanglish);
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.suggestedChips, isNotEmpty);
    });

    test('handles unknown query gracefully', () async {
      final reply = await engine.handle('cricket score enna', language: VoiceLanguage.englishTanglish);
      expect(reply.kind, equals(ReplyKind.info));
      expect(reply.text, contains('Puriyala'));
    });
  });

  group('Multilingual Trilingual Queries Tests', () {
    test('same query produces same kind and data in all three languages', () async {
      final replyEn = await engine.handle('today sales', language: AppLanguage.english);
      final replyTa = await engine.handle('today sales', language: AppLanguage.tamil);
      final replyTanglish = await engine.handle('today sales', language: AppLanguage.tanglish);

      expect(replyEn.kind, equals(ReplyKind.info));
      expect(replyTa.kind, equals(ReplyKind.info));
      expect(replyTanglish.kind, equals(ReplyKind.info));

      // English text contains English words
      expect(replyEn.text, contains("Today's sales"));
      expect(replyEn.text.contains(RegExp(r'[\u0B80-\u0BFF]')), isFalse);

      // Tamil text contains Tamil script
      expect(replyTa.text, contains('விற்பனை'));
      expect(replyTa.text.contains(RegExp(r'[\u0B80-\u0BFF]')), isTrue);

      // Tanglish text contains Tanglish words and no Tamil script
      expect(replyTanglish.text, contains('Innaiku sales'));
      expect(replyTanglish.text.contains(RegExp(r'[\u0B80-\u0BFF]')), isFalse);

      // Numbers are identical across all three
      final enNums = RegExp(r'\d+').allMatches(replyEn.text).map((m) => m.group(0)).toList();
      final taNums = RegExp(r'\d+').allMatches(replyTa.text).map((m) => m.group(0)).toList();
      final tanglishNums = RegExp(r'\d+').allMatches(replyTanglish.text).map((m) => m.group(0)).toList();

      expect(taNums, equals(enNums));
      expect(tanglishNums, equals(enNums));
    });

    test('action confirmation produces localized buttons and prompts across languages', () async {
      // 1. English confirmation
      final confirmEn = await engine.handle('10 sugar sold', language: AppLanguage.english);
      expect(confirmEn.kind, equals(ReplyKind.confirmation));
      expect(confirmEn.actionButtons.first.label, equals('Yes'));
      expect(confirmEn.text, contains('Record sale of 10'));

      // Cancel it
      await engine.handle('cancel', language: AppLanguage.english);

      // 2. Tamil confirmation
      final confirmTa = await engine.handle('10 sugar sold', language: AppLanguage.tamil);
      expect(confirmTa.kind, equals(ReplyKind.confirmation));
      expect(confirmTa.actionButtons.first.label, equals('ஆம்'));
      expect(confirmTa.text, contains('விற்பனை பதிவு செய்யவா?'));

      // Cancel it
      await engine.handle('cancel', language: AppLanguage.tamil);

      // 3. Tanglish confirmation
      final confirmTanglish = await engine.handle('10 sugar sold', language: AppLanguage.tanglish);
      expect(confirmTanglish.kind, equals(ReplyKind.confirmation));
      expect(confirmTanglish.actionButtons.first.label, equals('Aama'));
      expect(confirmTanglish.text, contains('sale record pannava?'));

      // Cancel it
      await engine.handle('cancel', language: AppLanguage.tanglish);
    });
  });
}
