import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/ai/gemini_client.dart';
import 'package:stock_mind/data/ai/gemini_models.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/data/database/database_seeder.dart';
import 'package:stock_mind/data/repositories/expense_repository.dart';
import 'package:stock_mind/data/repositories/product_repository.dart';
import 'package:stock_mind/data/repositories/sales_repository.dart';
import 'package:stock_mind/domain/assistant/engine/hybrid_assistant_engine.dart';
import 'package:stock_mind/domain/assistant/engine/rule_based_assistant_engine.dart';
import 'package:stock_mind/domain/services/analytics_service.dart';
import 'package:stock_mind/domain/services/discount_service.dart';
import 'package:stock_mind/domain/services/reorder_service.dart';
import 'package:stock_mind/domain/services/suggestions_service.dart';
import 'package:stock_mind/domain/voice/voice_models.dart';

class FakeGeminiClient implements GeminiClient {
  int extractIntentCallCount = 0;
  int rewriteReplyCallCount = 0;
  int answerOpenQuestionCallCount = 0;
  int askShopAssistantCallCount = 0;

  GeminiIntentResult? nextIntentResult;
  String? nextRewriteResult;
  GeminiShopResponse? nextShopResponse;
  Exception? errorToThrow;

  @override
  Future<bool> testConnection(String apiKey, {String? model}) async {
    if (apiKey.isEmpty) {
      throw const GeminiException(GeminiErrorType.noKey, 'No key');
    }
    if (errorToThrow != null) throw errorToThrow!;
    return true;
  }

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
    return nextShopResponse ??
        const GeminiShopResponse(
          kind: 'answer',
          reply: 'Here is information based on the shop snapshot.',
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
    if (errorToThrow != null) throw errorToThrow!;
    return nextIntentResult ??
        const GeminiIntentResult(intent: 'unknown', confidence: 0.1);
  }

  @override
  Future<String> rewriteReply({
    required String draftReply,
    required Map<String, dynamic> verifiedFacts,
    AppLanguage language = AppLanguage.english,
  }) async {
    rewriteReplyCallCount++;
    if (errorToThrow != null) throw errorToThrow!;
    return nextRewriteResult ?? draftReply;
  }

  @override
  Future<String> answerOpenQuestion({
    required String question,
    required Map<String, dynamic> verifiedFacts,
    AppLanguage language = AppLanguage.english,
  }) async {
    answerOpenQuestionCallCount++;
    if (errorToThrow != null) throw errorToThrow!;
    return nextRewriteResult ?? 'Answer based on facts.';
  }
}

void main() {
  late AppDatabase db;
  late ProductRepository productRepo;
  late SalesRepository salesRepo;
  late ExpenseRepository expenseRepo;
  late RuleBasedAssistantEngine ruleEngine;
  late FakeGeminiClient fakeGemini;
  late HybridAssistantEngine hybridEngine;

  bool geminiEnabled = true;
  String? apiKey = 'valid_test_key';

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

    fakeGemini = FakeGeminiClient();
    geminiEnabled = true;
    apiKey = 'valid_test_key';

    hybridEngine = HybridAssistantEngine(
      ruleEngine: ruleEngine,
      geminiClient: fakeGemini,
      productRepository: productRepo,
      isGeminiEnabled: () async => geminiEnabled,
      getApiKey: () async => apiKey,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('HybridAssistantEngine Safety & Routing Tests', () {
    test(
      'when apiKey is empty, zero Gemini calls occur and rule engine executes',
      () async {
        apiKey = '';
        final reply = await hybridEngine.handle(
          'today sales',
          language: AppLanguage.english,
        );
        expect(fakeGemini.extractIntentCallCount, equals(0));
        expect(reply.isAiGenerated, isFalse);
        expect(reply.aiBadgeText, equals('Offline mode'));
        expect(reply.text, contains('sales'));
      },
    );

    test('when toggle is disabled, zero Gemini calls occur', () async {
      geminiEnabled = false;
      final reply = await hybridEngine.handle(
        'today sales',
        language: AppLanguage.english,
      );
      expect(fakeGemini.extractIntentCallCount, equals(0));
      expect(reply.isAiGenerated, isFalse);
    });

    test(
      'high confidence rule query executes directly without Gemini call',
      () async {
        // "10 sugar vitten" has 1.0 confidence in rule parser
        final reply = await hybridEngine.handle(
          '10 sugar vitten',
          language: AppLanguage.english,
        );
        expect(fakeGemini.extractIntentCallCount, equals(0));
        expect(reply.kind, equals(ReplyKind.confirmation));
        expect(reply.text, contains('Record sale of 10'));
      },
    );

    test(
      'low confidence / colloquial utterance uses Gemini to extract valid intent and goes through confirmation',
      () async {
        hybridEngine.resetRateLimiter();
        fakeGemini.nextShopResponse = const GeminiShopResponse(
          kind: 'action',
          reply: 'Sell 5 kg White Refined Sugar?',
          action: GeminiShopAction(
            intent: 'recordSale',
            product: 'White Refined Sugar',
            quantity: 5.0,
            unit: 'kg',
          ),
        );

        final reply = await hybridEngine.handle(
          'naan oru periya parcel anupinen',
          language: AppLanguage.english,
        );

        expect(fakeGemini.askShopAssistantCallCount, equals(1));
        expect(reply.kind, equals(ReplyKind.confirmation));
        expect(reply.text, contains('Record sale'));
        expect(reply.isAiGenerated, isTrue);
        expect(reply.aiBadgeText, equals('✨ AI'));

        // Now confirm: must execute atomically in DB through rule engine
        final confirmReply = await hybridEngine.handle(
          'aama',
          language: AppLanguage.english,
        );
        expect(confirmReply.kind, equals(ReplyKind.success));
        expect(confirmReply.text, contains('Recorded sale'));

        final sugar = (await productRepo.getAllProducts()).firstWhere(
          (p) => p.name.contains('Sugar'),
        );
        expect(sugar.stock, equals(80.0)); // 85 - 5
      },
    );

    test(
      'invented product from Gemini is strictly rejected and falls back safely',
      () async {
        hybridEngine.resetRateLimiter();
        fakeGemini.nextShopResponse = const GeminiShopResponse(
          kind: 'action',
          reply: 'Sell 10 Super Brand?',
          action: GeminiShopAction(
            intent: 'recordSale',
            product: 'Super Nonexistent Hallucinated Brand',
            quantity: 10.0,
          ),
        );

        final reply = await hybridEngine.handle(
          'some strange product phrase',
          language: AppLanguage.english,
        );
        expect(fakeGemini.askShopAssistantCallCount, equals(1));
        // Rejection falls back to offline router
        expect(reply.isAiGenerated, isFalse);
      },
    );

    test(
      'negative quantity from Gemini is rejected and falls back safely',
      () async {
        hybridEngine.resetRateLimiter();
        fakeGemini.nextShopResponse = const GeminiShopResponse(
          kind: 'action',
          reply: 'Sell -5 Sugar?',
          action: GeminiShopAction(
            intent: 'recordSale',
            product: 'White Refined Sugar',
            quantity: -5.0,
          ),
        );

        final reply = await hybridEngine.handle(
          'negative quantity sale',
          language: AppLanguage.english,
        );
        expect(reply.isAiGenerated, isFalse);
      },
    );

    test(
      'network timeout / offline error falls back safely to rule engine',
      () async {
        fakeGemini.errorToThrow = const GeminiException(
          GeminiErrorType.timeout,
          'Timed out',
        );

        final reply = await hybridEngine.handle(
          'today sales',
          language: AppLanguage.english,
        );
        expect(reply.text, contains('sales'));
        expect(reply.isAiGenerated, isFalse);
        expect(reply.aiBadgeText, equals('Offline mode'));
      },
    );

    test('HTTP 429 quota exceeded falls back safely to rule engine', () async {
      fakeGemini.errorToThrow = const GeminiException(
        GeminiErrorType.quotaExceeded,
        'Quota exceeded',
        429,
      );

      final reply = await hybridEngine.handle(
        'today sales',
        language: AppLanguage.english,
      );
      expect(reply.text, contains('sales'));
      expect(reply.isAiGenerated, isFalse);
    });

    test(
      'Number guard replaces hallucinated rewrite with deterministic template',
      () async {
        fakeGemini.nextRewriteResult =
            'Innaiku sales 99999 rupees vandhadhu!'; // 99999 is hallucinated!

        final reply = await hybridEngine.handle(
          'innaiku sales sollunga',
          language: AppLanguage.english,
        );
        // Hallucinated number 99999 must NOT be in the reply
        expect(reply.text.contains('99999'), isFalse);
      },
    );

    test(
      'repeated queries hit in-memory cache and do not re-call Gemini',
      () async {
        hybridEngine.resetRateLimiter();
        fakeGemini.nextShopResponse = const GeminiShopResponse(
          kind: 'answer',
          reply: 'Cached answer',
        );

        final q = 'naan oru periya parcel anupinen cache test';
        await hybridEngine.handle(q, language: AppLanguage.english);
        expect(fakeGemini.askShopAssistantCallCount, equals(1));

        // Same query again within cache TTL
        await hybridEngine.handle(q, language: AppLanguage.english);
        expect(
          fakeGemini.askShopAssistantCallCount,
          equals(1),
        ); // Still 1, served from cache!
      },
    );
  });
}
