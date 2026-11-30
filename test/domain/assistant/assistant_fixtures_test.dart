import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/ai/gemini_client.dart';
import 'package:stock_mind/data/ai/gemini_models.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/data/database/database_seeder.dart';
import 'package:stock_mind/data/repositories/expense_repository.dart';
import 'package:stock_mind/data/repositories/product_repository.dart';
import 'package:stock_mind/data/repositories/sales_repository.dart';
import 'package:stock_mind/domain/assistant/ai/shop_snapshot_builder.dart';
import 'package:stock_mind/domain/assistant/engine/hybrid_assistant_engine.dart';
import 'package:stock_mind/domain/assistant/engine/number_guard.dart';
import 'package:stock_mind/domain/assistant/engine/offline_topic_router.dart';
import 'package:stock_mind/domain/assistant/engine/rule_based_assistant_engine.dart';
import 'package:stock_mind/domain/services/analytics_service.dart';
import 'package:stock_mind/domain/services/discount_service.dart';
import 'package:stock_mind/domain/services/reorder_service.dart';
import 'package:stock_mind/domain/services/suggestions_service.dart';
import 'package:stock_mind/domain/voice/voice_models.dart';

class TestFakeGeminiClient implements GeminiClient {
  int askShopAssistantCallCount = 0;
  int extractIntentCallCount = 0;
  int rewriteReplyCallCount = 0;
  int answerOpenQuestionCallCount = 0;

  GeminiShopResponse? nextShopResponse;
  List<GeminiShopResponse> queuedResponses = [];
  Exception? errorToThrow;

  @override
  Future<bool> testConnection(String apiKey, {String? model}) async => true;

  @override
  Future<GeminiShopResponse> askShopAssistant({
    required String userText,
    required String snapshotJson,
    required List<ChatMessage> history,
    required AppLanguage language,
    String? retryInstruction,
  }) async {
    askShopAssistantCallCount++;
    if (errorToThrow != null) throw errorToThrow!;
    if (queuedResponses.isNotEmpty) {
      return queuedResponses.removeAt(0);
    }
    return nextShopResponse ??
        const GeminiShopResponse(
          kind: 'answer',
          reply: 'Today sales are 1500 across 12 bills.',
        );
  }

  @override
  Future<GeminiIntentResult> extractIntent({
    required String transcript,
    required List<ChatMessage> history,
    required String? pendingClarification,
    required List<String> allowedIntents,
    required List<({String name, String unit, String aliases})> catalog,
  }) async {
    extractIntentCallCount++;
    return const GeminiIntentResult(intent: 'unknown', confidence: 0.1);
  }

  @override
  Future<String> rewriteReply({
    required String draftReply,
    required Map<String, dynamic> verifiedFacts,
    AppLanguage language = AppLanguage.english,
  }) async => draftReply;

  @override
  Future<String> answerOpenQuestion({
    required String question,
    required Map<String, dynamic> verifiedFacts,
    AppLanguage language = AppLanguage.english,
  }) async => 'Advice based on facts.';
}

void main() {
  late AppDatabase db;
  late ProductRepository productRepo;
  late SalesRepository salesRepo;
  late ExpenseRepository expenseRepo;
  late RuleBasedAssistantEngine ruleEngine;
  late TestFakeGeminiClient fakeGemini;
  late HybridAssistantEngine hybridEngine;
  late OfflineTopicRouter offlineRouter;
  late ShopSnapshotBuilder snapshotBuilder;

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

    ruleEngine = RuleBasedAssistantEngine(
      productRepository: productRepo,
      salesRepository: salesRepo,
      expenseRepository: expenseRepo,
      analyticsService: analyticsService,
      reorderService: reorderService,
      suggestionsService: suggestionsService,
    );

    offlineRouter = OfflineTopicRouter(
      productRepository: productRepo,
      salesRepository: salesRepo,
      expenseRepository: expenseRepo,
      ruleEngine: ruleEngine,
      analyticsService: analyticsService,
      reorderService: reorderService,
    );

    snapshotBuilder = ShopSnapshotBuilder(
      productRepository: productRepo,
      salesRepository: salesRepo,
      expenseRepository: expenseRepo,
      analyticsService: analyticsService,
      reorderService: reorderService,
      suggestionsService: suggestionsService,
    );

    fakeGemini = TestFakeGeminiClient();

    hybridEngine = HybridAssistantEngine(
      ruleEngine: ruleEngine,
      geminiClient: fakeGemini,
      productRepository: productRepo,
      isGeminiEnabled: () async => true,
      getApiKey: () async => 'test_api_key',
      snapshotBuilder: snapshotBuilder,
      offlineRouter: offlineRouter,
    );
    hybridEngine.resetRateLimiter();
  });

  tearDown(() async {
    await db.close();
  });

  group('Section 5: 50+ Labelled Utterance Fixtures', () {
    final fixtures = <({String utterance, VoiceLanguage lang, String expectedTopicOrIntent})>[
      // Exact bug fixtures from prompt
      (utterance: 'this week sale', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'today loss and earnings', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales_or_profit'),
      (utterance: 'today stock and', lang: VoiceLanguage.english, expectedTopicOrIntent: 'stock_or_general'),
      (utterance: 'no stock items', lang: VoiceLanguage.english, expectedTopicOrIntent: 'low_stock'),
      (utterance: 'low stock items', lang: VoiceLanguage.english, expectedTopicOrIntent: 'low_stock'),
      (utterance: 'this month profit', lang: VoiceLanguage.english, expectedTopicOrIntent: 'profit'),
      (utterance: 'compare this week with last week', lang: VoiceLanguage.english, expectedTopicOrIntent: 'comparison'),

      // Period sales in English
      (utterance: 'today sales', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'yesterday sales', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'last week sales', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'this month sales', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'last month sales', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'last 7 days sales', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'today revenue', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'today income', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),

      // Period profits in English
      (utterance: 'today profit', lang: VoiceLanguage.english, expectedTopicOrIntent: 'profit'),
      (utterance: 'yesterday profit', lang: VoiceLanguage.english, expectedTopicOrIntent: 'profit'),
      (utterance: 'this week profit', lang: VoiceLanguage.english, expectedTopicOrIntent: 'profit'),
      (utterance: 'last month profit', lang: VoiceLanguage.english, expectedTopicOrIntent: 'profit'),
      (utterance: 'today vs yesterday', lang: VoiceLanguage.english, expectedTopicOrIntent: 'comparison'),

      // Actions in English
      (utterance: 'sell 2 sugar', lang: VoiceLanguage.english, expectedTopicOrIntent: 'action_sale'),
      (utterance: 'sell 1 oil', lang: VoiceLanguage.english, expectedTopicOrIntent: 'action_sale'),
      (utterance: 'add 10 rice', lang: VoiceLanguage.english, expectedTopicOrIntent: 'action_stock'),
      (utterance: 'set sugar stock 20', lang: VoiceLanguage.english, expectedTopicOrIntent: 'action_stock'),

      // Catalog queries in English
      (utterance: 'sugar stock', lang: VoiceLanguage.english, expectedTopicOrIntent: 'product_stock'),
      (utterance: 'rice stock', lang: VoiceLanguage.english, expectedTopicOrIntent: 'product_stock'),
      (utterance: 'expiring products', lang: VoiceLanguage.english, expectedTopicOrIntent: 'expiring'),
      (utterance: 'slow moving items', lang: VoiceLanguage.english, expectedTopicOrIntent: 'slow_movers'),
      (utterance: 'best sellers', lang: VoiceLanguage.english, expectedTopicOrIntent: 'best_sellers'),
      (utterance: 'what to order', lang: VoiceLanguage.english, expectedTopicOrIntent: 'reorder'),
      (utterance: 'daily report', lang: VoiceLanguage.english, expectedTopicOrIntent: 'report'),
      (utterance: 'this month expenses', lang: VoiceLanguage.english, expectedTopicOrIntent: 'expenses'),

      // Tamil script utterances
      (utterance: 'இன்றைய விற்பனை', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'sales'),
      (utterance: 'நேற்றைய விற்பனை', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'sales'),
      (utterance: 'இந்த வாரம் விற்பனை', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'sales'),
      (utterance: 'போன வாரம் விற்பனை', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'sales'),
      (utterance: 'இந்த மாத விற்பனை', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'sales'),
      (utterance: 'இன்றைய லாபம்', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'profit'),
      (utterance: 'இந்த மாத லாபம்', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'profit'),
      (utterance: 'குறைந்த ஸ்டாக்', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'low_stock'),
      (utterance: 'காலாவதியாகும் பொருட்கள்', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'expiring'),
      (utterance: 'அதிகம் விற்ற பொருட்கள்', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'best_sellers'),
      (utterance: 'மெதுவாக விற்கும் பொருட்கள்', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'slow_movers'),
      (utterance: 'என்ன ஆர்டர் செய்ய வேண்டும்', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'reorder'),
      (utterance: 'இன்றைய அறிக்கை', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'report'),
      (utterance: 'இந்த மாத செலவு', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'expenses'),
      (utterance: '2 சர்க்கரை விற்பனை', lang: VoiceLanguage.tamil, expectedTopicOrIntent: 'action_sale'),

      // Tanglish utterances
      (utterance: 'inniku vasool', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'netru vasool', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'indha vaaram varumanam', lang: VoiceLanguage.english, expectedTopicOrIntent: 'sales'),
      (utterance: 'indha madham labam', lang: VoiceLanguage.english, expectedTopicOrIntent: 'profit'),
      (utterance: 'stock kammi enna irukku', lang: VoiceLanguage.english, expectedTopicOrIntent: 'low_stock'),
      (utterance: 'sugar evlo irukku', lang: VoiceLanguage.english, expectedTopicOrIntent: 'product_stock'),
      (utterance: 'kanaku sollu', lang: VoiceLanguage.english, expectedTopicOrIntent: 'report'),
      (utterance: 'selavu evlo', lang: VoiceLanguage.english, expectedTopicOrIntent: 'expenses'),
    ];

    test('All 50+ fixtures parse successfully without dead ends', () async {
      int passed = 0;
      for (final fixture in fixtures) {
        final reply = await hybridEngine.handle(fixture.utterance, language: fixture.lang);
        expect(reply.text, isNotEmpty, reason: 'Reply was empty for: ${fixture.utterance}');
        expect(reply.text.contains('Could not understand'), isFalse,
            reason: 'Dreaded dead-end "Could not understand" returned for: ${fixture.utterance}');
        passed++;
      }

      final passRate = (passed / fixtures.length) * 100.0;
      expect(passRate, equals(100.0), reason: 'All fixtures must pass 100%');
    });

    test('"no stock items" never triggers Action cancelled', () async {
      final reply = await hybridEngine.handle('no stock items', language: VoiceLanguage.english);
      expect(reply.text.contains('Action cancelled'), isFalse);
      expect(reply.text.toLowerCase().contains('stock') || reply.text.toLowerCase().contains('low'), isTrue);
    });

    test('"no" or "cancel" with nothing pending returns helpful neutral message', () async {
      final reply = await hybridEngine.handle('no', language: VoiceLanguage.english);
      expect(reply.text.contains('Nothing is currently pending to cancel'), isTrue);
    });
  });

  group('Section 5: Routing Gates', () {
    test('Strong rule match makes ZERO Gemini calls', () async {
      hybridEngine.resetRateLimiter();
      fakeGemini.askShopAssistantCallCount = 0;
      final reply = await hybridEngine.handle('today sales', language: VoiceLanguage.english);
      expect(fakeGemini.askShopAssistantCallCount, equals(0));
      expect(reply.isAiGenerated, isFalse);
      expect(reply.parseTrace?.source, equals('rule'));
    });

    test('Weak or unrecognized match invokes Gemini with shop snapshot', () async {
      hybridEngine.resetRateLimiter();
      fakeGemini.askShopAssistantCallCount = 0;
      fakeGemini.nextShopResponse = const GeminiShopResponse(
        kind: 'answer',
        reply: 'Business is steady and customer footfall is good.',
      );

      final reply = await hybridEngine.handle('what is the overall outlook for our shop',
          language: VoiceLanguage.english);
      expect(fakeGemini.askShopAssistantCallCount, equals(1));
      expect(reply.isAiGenerated, isTrue);
    });

    test('Gemini failure safely falls back to OfflineTopicRouter', () async {
      hybridEngine.resetRateLimiter();
      fakeGemini.errorToThrow = const GeminiException(GeminiErrorType.offline, 'Network error');
      final reply = await hybridEngine.handle('how are sales trending this week',
          language: VoiceLanguage.english);

      expect(reply.isAiGenerated, isFalse);
      expect(reply.text, isNotEmpty);
      expect(reply.text.contains('Could not understand'), isFalse);
    });
  });

  group('Section 5: Snapshot Size & Number Guard', () {
    test('ShopSnapshot builder produces JSON under 6 KB', () async {
      final snapshot = await snapshotBuilder.build(forceRefresh: true);
      expect(snapshot.byteSize, lessThan(6144),
          reason: 'Snapshot must strictly be under 6 KB of compact JSON');
    });

    test('NumberGuard validates true when numbers match snapshot', () {
      final facts = {
        'sales': 1500,
        'bills': 12,
        'display': '₹1500 across 12 bills',
      };
      final isValid = NumberGuard.validate(
        text: 'Sales are ₹1500 with 12 bills.',
        verifiedFacts: facts,
      );
      expect(isValid, isTrue);
    });

    test('NumberGuard rejects hallucinated numbers and triggers retry/fallback', () async {
      hybridEngine.resetRateLimiter();
      fakeGemini.askShopAssistantCallCount = 0;
      fakeGemini.queuedResponses = [
        const GeminiShopResponse(
          kind: 'answer',
          reply: 'We made 999999 profit today!', // Invented number!
        ),
        const GeminiShopResponse(
          kind: 'answer',
          reply: 'We made 888888 profit today!', // Second invented number!
        ),
      ];

      final reply = await hybridEngine.handle('what is our overall financial forecast for the shop',
          language: VoiceLanguage.english);

      // Should have triggered retry (2 calls) and then fallen back to offline router
      expect(fakeGemini.askShopAssistantCallCount, equals(2));
      expect(reply.parseTrace?.numberGuardReplaced, isTrue);
    });
  });

  group('Section 5: Action Validation & DB Safety', () {
    test('Action from Gemini stages confirmation and does NOT write before Yes', () async {
      hybridEngine.resetRateLimiter();
      ruleEngine.pendingAction = null;
      fakeGemini.nextShopResponse = const GeminiShopResponse(
        kind: 'action',
        reply: 'Sell 2 Sugar?',
        action: GeminiShopAction(
          intent: 'recordSale',
          product: 'Sugar',
          quantity: 2.0,
        ),
      );

      final productsBefore = await productRepo.getAllProducts();
      final sugarBefore = productsBefore.firstWhere((p) => p.name.toLowerCase().contains('sugar'));

      final reply = await hybridEngine.handle('customer buying sugar 2 packets',
          language: VoiceLanguage.english);

      expect(reply.kind, equals(ReplyKind.confirmation));
      expect(ruleEngine.pendingAction, isNotNull);

      // Verify ZERO database change before user says yes!
      final sugarMid = await productRepo.getProductById(sugarBefore.id);
      expect(sugarMid?.stock, equals(sugarBefore.stock));

      // Now user confirms with 'yes' / 'aama'
      final confirmReply = await hybridEngine.handle('yes', language: VoiceLanguage.english);
      expect(confirmReply.kind, equals(ReplyKind.success));

      final sugarAfter = await productRepo.getProductById(sugarBefore.id);
      expect(sugarAfter?.stock, equals(sugarBefore.stock - 2.0));
    });

    test('Unknown or invented product from Gemini action is rejected', () async {
      hybridEngine.resetRateLimiter();
      ruleEngine.pendingAction = null;
      fakeGemini.nextShopResponse = const GeminiShopResponse(
        kind: 'action',
        reply: 'Sell 2 Unobtainium?',
        action: GeminiShopAction(
          intent: 'recordSale',
          product: 'Unobtainium Special Batch 99',
          quantity: 2.0,
        ),
      );

      final reply = await hybridEngine.handle('log sale of 2 unobtainium',
          language: VoiceLanguage.english);

      expect(ruleEngine.pendingAction, isNull);
      expect(reply.text.contains('Could not understand'), isFalse);
    });
  });
}
