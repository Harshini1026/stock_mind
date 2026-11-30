import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../data/ai/gemini_client.dart';
import '../../../data/ai/gemini_models.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/product_repository.dart';
import '../../voice/speech_services.dart';
import '../../voice/voice_models.dart';
import '../ai/shop_snapshot_builder.dart';
import '../intent/intent_models.dart';
import '../intent/intent_parser.dart';
import '../nlp/product_matcher.dart';
import 'number_guard.dart';
import 'offline_topic_router.dart';
import 'rule_based_assistant_engine.dart';
import 'tts_text_helper.dart';

/// Cache entry for rate-limiting and duplicate speech query caching
class _CacheEntry {
  final AssistantReply reply;
  final DateTime expiresAt;

  const _CacheEntry(this.reply, this.expiresAt);
}

/// Hybrid engine wrapping RuleBasedAssistantEngine with a grounded, number-guarded Gemini layer
/// and an intelligent OfflineTopicRouter fallback.
class HybridAssistantEngine implements AssistantEngine {
  final RuleBasedAssistantEngine ruleEngine;
  final GeminiClient geminiClient;
  final ProductRepository productRepository;
  final Future<bool> Function() isGeminiEnabled;
  final Future<String?> Function() getApiKey;
  final ShopSnapshotBuilder snapshotBuilder;
  final OfflineTopicRouter offlineRouter;

  final Map<String, _CacheEntry> _cache = {};
  final List<DateTime> _requestTimestamps = [];
  final List<ChatMessage> _chatHistory = [];
  static const int _rateLimitPerMinute = 12;

  HybridAssistantEngine({
    required this.ruleEngine,
    required this.geminiClient,
    required this.productRepository,
    required this.isGeminiEnabled,
    required this.getApiKey,
    ShopSnapshotBuilder? snapshotBuilder,
    OfflineTopicRouter? offlineRouter,
  })  : snapshotBuilder = snapshotBuilder ??
            ShopSnapshotBuilder(
              productRepository: productRepository,
              salesRepository: ruleEngine.salesRepository,
              expenseRepository: ruleEngine.expenseRepository,
              analyticsService: ruleEngine.analyticsService,
              reorderService: ruleEngine.reorderService,
              suggestionsService: ruleEngine.suggestionsService,
            ),
        offlineRouter = offlineRouter ??
            OfflineTopicRouter(
              productRepository: productRepository,
              salesRepository: ruleEngine.salesRepository,
              expenseRepository: ruleEngine.expenseRepository,
              ruleEngine: ruleEngine,
              analyticsService: ruleEngine.analyticsService,
              reorderService: ruleEngine.reorderService,
            );

  @override
  Future<AssistantReply> handle(String text, {required VoiceLanguage language}) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) {
      return ruleEngine.handle(cleanText, language: language);
    }

    final stopwatch = Stopwatch()..start();

    // 0. Routing rule (1): A pending confirmation or clarification and a yes, no, cancel
    // or product reply -> rule engine strictly.
    if (ruleEngine.pendingAction != null ||
        ruleEngine.pendingDraftAction != null ||
        ruleEngine.pendingClarification != null) {
      final reply = await ruleEngine.handle(cleanText, language: language);
      return _tagOfflineReply(reply);
    }

    // Check in-memory cache
    final cached = _cache[cleanText.toLowerCase()];
    if (cached != null && DateTime.now().isBefore(cached.expiresAt)) {
      return cached.reply;
    }

    // Routing rule (2): Run deterministic Rule Parser.
    final products = await productRepository.getAllProducts();
    final parser = IntentParser(products);
    final ruleParseResult = parser.parse(cleanText);

    // If Rule Parser has HIGH confidence (>= 0.75), execute directly with ZERO Gemini call!
    if (ruleParseResult.confidenceLevel == ConfidenceLevel.high) {
      final reply = await ruleEngine.handle(cleanText, language: language);
      return _tagOfflineReply(
        reply,
        trace: GeminiTrace(
          source: 'rule',
          geminiCalled: false,
          validated: true,
          rawTranscript: cleanText,
          normalizedText: ruleParseResult.normalizedText,
          ruleIntent: ruleParseResult.intent.name,
          ruleConfidence: ruleParseResult.confidence,
          matchedProduct: ruleParseResult.entities.product?.name,
          geminiCallReason: 'Strong rule match (zero Gemini calls)',
          latency: stopwatch.elapsed,
        ),
      );
    }

    // Routing rule (3): Everything else -> Gemini when AI is on, key exists, and rate limit allows.
    final enabled = await isGeminiEnabled();
    final key = (await getApiKey())?.trim();
    final hasKey = key != null && key.isNotEmpty;
    final rateLimitPassed = _checkRateLimit();

    if (!enabled || !hasKey || !rateLimitPassed) {
      // Offline fallback: Use OfflineTopicRouter
      final offlineReply = await offlineRouter.route(cleanText, language: language);
      final isRateLimited = enabled && hasKey && !rateLimitPassed;
      final notice = isRateLimited
          ? (language == VoiceLanguage.tamil
              ? '[AI இலவச வரம்பு எட்டப்பட்டது (12 RPM). ஆஃப்லைன் தகவல்]\n\n'
              : '[AI rate limit reached (12 RPM). Using offline data]\n\n')
          : '';

      return _tagOfflineReply(
        offlineReply.copyWith(
          text: '$notice${offlineReply.text}',
          spokenText: offlineReply.spokenText,
        ),
        trace: GeminiTrace(
          source: 'offline_router',
          geminiCalled: false,
          validated: false,
          rawTranscript: cleanText,
          normalizedText: ruleParseResult.normalizedText,
          ruleIntent: ruleParseResult.intent.name,
          ruleConfidence: ruleParseResult.confidence,
          matchedProduct: ruleParseResult.entities.product?.name,
          geminiCallReason: !enabled
              ? 'AI toggle is off'
              : (!hasKey ? 'No API key configured' : 'Local rate limit exceeded (12 RPM)'),
          errorType: isRateLimited
              ? 'quota or rate limit'
              : (!hasKey ? 'no key' : (!enabled ? 'toggle off' : null)),
          rejectionReason: !enabled
              ? 'Gemini disabled'
              : (!hasKey ? 'No API key' : 'Rate limited: 12 requests/min free tier reached'),
          latency: stopwatch.elapsed,
        ),
      );
    }

    // Routing rule (3) continued: Call Gemini with Shop Snapshot
    int? snapshotBytes;
    try {
      final snapshot = await snapshotBuilder.build();
      snapshotBytes = snapshot.byteSize;

      GeminiShopResponse geminiResponse = await geminiClient.askShopAssistant(
        userText: cleanText,
        snapshotJson: snapshot.jsonString,
        history: _chatHistory,
        language: language == VoiceLanguage.tamil ? AppLanguage.tamil : AppLanguage.english,
      );

      // --- CASE A: Action intent ---
      if (geminiResponse.kind == 'action' && geminiResponse.action != null) {
        final action = geminiResponse.action!;

        // Quantity check: must be positive if specified
        if (action.quantity != null && action.quantity! <= 0) {
          return _fallbackToOfflineRouter(
            cleanText: cleanText,
            language: language,
            ruleParseResult: ruleParseResult,
            latency: stopwatch.elapsed,
            snapshotBytes: snapshotBytes,
            rejectionReason: 'Non-positive quantity (${action.quantity}) rejected',
          );
        }

        // Product resolution: must match real catalog via ProductMatcher
        Product? validatedProduct;
        if (action.product != null && action.product!.isNotEmpty) {
          final matcher = ProductMatcher(products);
          final matchRes = matcher.match(action.product!);
          if (matchRes.hasMatch) {
            validatedProduct = matchRes.bestMatch;
          } else {
            // Invented product! Reject and fallback to offline router
            return _fallbackToOfflineRouter(
              cleanText: cleanText,
              language: language,
              ruleParseResult: ruleParseResult,
              latency: stopwatch.elapsed,
              snapshotBytes: snapshotBytes,
              rejectionReason: 'Invented product "${action.product}" rejected',
            );
          }
        }

        AssistantIntent? actionIntent;
        if (action.intent != null) {
          for (final i in AssistantIntent.values) {
            if (i.name.toLowerCase() == action.intent!.toLowerCase()) {
              actionIntent = i;
              break;
            }
          }
        }

        if (actionIntent != null && validatedProduct != null) {
          final actionReply = await ruleEngine.handleActionRequest(
            intent: actionIntent,
            product: validatedProduct,
            quantity: action.quantity ?? 1.0,
            unit: action.unit,
            language: language,
          );

          _addToHistory(cleanText, actionReply.text);
          return actionReply.copyWith(
            isAiGenerated: true,
            aiBadgeText: '✨ AI',
            parseTrace: GeminiTrace(
              source: 'gemini_action',
              geminiCalled: true,
              validated: true,
              rawTranscript: cleanText,
              normalizedText: ruleParseResult.normalizedText,
              ruleIntent: actionIntent.name,
              ruleConfidence: 0.95,
              matchedProduct: validatedProduct.name,
              geminiCallReason: 'Gemini action validated and staged for confirmation',
              snapshotSize: snapshotBytes,
              latency: stopwatch.elapsed,
            ),
          );
        }
      }

      // --- CASE B: Clarify ---
      if (geminiResponse.kind == 'clarify') {
        final clarifyReply = AssistantReply(
          text: geminiResponse.reply,
          spokenText: TtsTextHelper.formatForSpeech(geminiResponse.reply, language),
          kind: ReplyKind.clarification,
          isAiGenerated: true,
          aiBadgeText: '✨ AI',
          parseTrace: GeminiTrace(
            source: 'gemini_clarify',
            geminiCalled: true,
            validated: true,
            rawTranscript: cleanText,
            normalizedText: ruleParseResult.normalizedText,
            ruleIntent: 'clarify',
            ruleConfidence: 0.9,
            geminiCallReason: 'Gemini asked clarification question',
            snapshotSize: snapshotBytes,
            latency: stopwatch.elapsed,
          ),
        );
        _addToHistory(cleanText, geminiResponse.reply);
        return clarifyReply;
      }

      // --- CASE C: Answer (with strict NUMBER GUARD) ---
      bool isNumberValid = NumberGuard.validate(
        text: geminiResponse.reply,
        verifiedFacts: snapshot.data,
        userText: cleanText,
      );

      bool numberGuardReplaced = false;

      if (!isNumberValid) {
        // Retry ONCE telling the model to use only the snapshot display strings
        try {
          final retriedResponse = await geminiClient.askShopAssistant(
            userText: cleanText,
            snapshotJson: snapshot.jsonString,
            history: _chatHistory,
            language: language == VoiceLanguage.tamil ? AppLanguage.tamil : AppLanguage.english,
            retryInstruction:
                'Use ONLY numbers that appear in the snapshot display strings. Do not invent or calculate numbers.',
          );

          if (NumberGuard.validate(
            text: retriedResponse.reply,
            verifiedFacts: snapshot.data,
            userText: cleanText,
          )) {
            geminiResponse = retriedResponse;
            isNumberValid = true;
          } else {
            numberGuardReplaced = true;
          }
        } catch (_) {
          numberGuardReplaced = true;
        }
      }

      if (!isNumberValid || numberGuardReplaced) {
        // Guard failed twice: fall back to offline router
        final offlineReply = await offlineRouter.route(cleanText, language: language);
        return _tagOfflineReply(
          offlineReply,
          trace: GeminiTrace(
            source: 'offline_router_number_guard_fallback',
            geminiCalled: true,
            validated: false,
            numberGuardReplaced: true,
            rawTranscript: cleanText,
            normalizedText: ruleParseResult.normalizedText,
            ruleIntent: ruleParseResult.intent.name,
            ruleConfidence: ruleParseResult.confidence,
            geminiCallReason:
                'NumberGuard rejected hallucinated numbers after retry; using offline router',
            snapshotSize: snapshotBytes,
            latency: stopwatch.elapsed,
          ),
        );
      }

      // Valid Gemini response!
      final aiReply = AssistantReply(
        text: geminiResponse.reply,
        spokenText: TtsTextHelper.formatForSpeech(geminiResponse.reply, language),
        kind: ReplyKind.info,
        isAiGenerated: true,
        aiBadgeText: '✨ AI',
        parseTrace: GeminiTrace(
          source: 'gemini',
          geminiCalled: true,
          validated: true,
          rawTranscript: cleanText,
          normalizedText: ruleParseResult.normalizedText,
          ruleIntent: 'gemini_answer',
          ruleConfidence: 0.95,
          geminiCallReason: 'Answered from shop snapshot with verified numbers',
          snapshotSize: snapshotBytes,
          latency: stopwatch.elapsed,
        ),
      );

      _storeInCache(cleanText.toLowerCase(), aiReply);
      _addToHistory(cleanText, geminiResponse.reply);
      return aiReply;
    } catch (e) {
      debugPrint('Gemini call failed safely: $e');
      String errorType = 'other';
      if (e is GeminiException) {
        errorType = switch (e.type) {
          GeminiErrorType.noKey => 'no key',
          GeminiErrorType.offline => 'offline',
          GeminiErrorType.quotaExceeded => 'quota or rate limit',
          GeminiErrorType.modelNotFound => 'model not found',
          GeminiErrorType.timeout => 'timeout',
          GeminiErrorType.badResponse => 'bad response',
          GeminiErrorType.other => 'other',
        };
      }

      // Safe fallback to OfflineTopicRouter (Routing rule 4)
      final reply = await offlineRouter.route(cleanText, language: language);
      return _tagOfflineReply(
        reply,
        trace: GeminiTrace(
          source: 'offline_router_gemini_error',
          geminiCalled: true,
          validated: false,
          rawTranscript: cleanText,
          normalizedText: ruleParseResult.normalizedText,
          ruleIntent: ruleParseResult.intent.name,
          ruleConfidence: ruleParseResult.confidence,
          matchedProduct: ruleParseResult.entities.product?.name,
          geminiCallReason: 'Gemini error encountered: $e',
          errorType: errorType,
          rejectionReason: e.toString(),
          snapshotSize: snapshotBytes,
          latency: stopwatch.elapsed,
        ),
      );
    }
  }

  Future<AssistantReply> _fallbackToOfflineRouter({
    required String cleanText,
    required VoiceLanguage language,
    required ParseResult ruleParseResult,
    required Duration latency,
    required int? snapshotBytes,
    required String rejectionReason,
  }) async {
    final offlineReply = await offlineRouter.route(cleanText, language: language);
    return _tagOfflineReply(
      offlineReply,
      trace: GeminiTrace(
        source: 'offline_router_validation_fallback',
        geminiCalled: true,
        validated: false,
        rawTranscript: cleanText,
        normalizedText: ruleParseResult.normalizedText,
        ruleIntent: ruleParseResult.intent.name,
        ruleConfidence: ruleParseResult.confidence,
        matchedProduct: ruleParseResult.entities.product?.name,
        geminiCallReason: rejectionReason,
        rejectionReason: rejectionReason,
        snapshotSize: snapshotBytes,
        latency: latency,
      ),
    );
  }

  AssistantReply _tagOfflineReply(AssistantReply reply, {GeminiTrace? trace}) {
    return AssistantReply(
      text: reply.text,
      spokenText: reply.spokenText,
      kind: reply.kind,
      actionButtons: reply.actionButtons,
      suggestedChips: reply.suggestedChips,
      parseTrace: trace ?? reply.parseTrace,
      isAiGenerated: false,
      aiBadgeText: 'Offline mode',
    );
  }

  bool _checkRateLimit() {
    final now = DateTime.now();
    _requestTimestamps.removeWhere((t) => now.difference(t).inSeconds > 60);
    if (_requestTimestamps.length >= _rateLimitPerMinute) {
      return false;
    }
    _requestTimestamps.add(now);
    return true;
  }

  @visibleForTesting
  void resetRateLimiter() {
    _requestTimestamps.clear();
    _cache.clear();
  }

  void _storeInCache(String key, AssistantReply reply) {
    _cache[key] = _CacheEntry(reply, DateTime.now().add(const Duration(seconds: 30)));
    if (_cache.length > 50) {
      final now = DateTime.now();
      _cache.removeWhere((_, entry) => now.isAfter(entry.expiresAt));
    }
  }

  void _addToHistory(String userText, String replyText) {
    final now = DateTime.now();
    _chatHistory.add(ChatMessage(
      id: 'user_${now.millisecondsSinceEpoch}',
      role: MessageRole.user,
      text: userText,
      createdAt: now,
    ));
    _chatHistory.add(ChatMessage(
      id: 'asst_${now.millisecondsSinceEpoch}',
      role: MessageRole.assistant,
      text: replyText,
      createdAt: now,
    ));
    if (_chatHistory.length > 12) {
      _chatHistory.removeRange(0, _chatHistory.length - 12);
    }
  }
}
