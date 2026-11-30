import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../data/ai/gemini_client.dart';
import '../../../data/ai/gemini_models.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/product_repository.dart';
import '../../voice/speech_services.dart';
import '../../voice/voice_models.dart';
import '../intent/intent_models.dart';
import '../intent/intent_parser.dart';
import '../nlp/product_matcher.dart';
import 'number_guard.dart';
import 'rule_based_assistant_engine.dart';
import 'tts_text_helper.dart';

/// Cache entry for rate-limiting and duplicate speech query caching
class _CacheEntry {
  final AssistantReply reply;
  final DateTime expiresAt;

  const _CacheEntry(this.reply, this.expiresAt);
}

/// Hybrid engine wrapping RuleBasedAssistantEngine with an optional, safe Gemini layer.
class HybridAssistantEngine implements AssistantEngine {
  final RuleBasedAssistantEngine ruleEngine;
  final GeminiClient geminiClient;
  final ProductRepository productRepository;
  final Future<bool> Function() isGeminiEnabled;
  final Future<String?> Function() getApiKey;

  final Map<String, _CacheEntry> _cache = {};
  final List<DateTime> _requestTimestamps = [];
  static const int _rateLimitPerMinute = 12;

  HybridAssistantEngine({
    required this.ruleEngine,
    required this.geminiClient,
    required this.productRepository,
    required this.isGeminiEnabled,
    required this.getApiKey,
  });

  @override
  Future<AssistantReply> handle(String text, {required VoiceLanguage language}) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) {
      return ruleEngine.handle(cleanText, language: language);
    }

    final stopwatch = Stopwatch()..start();

    // 0. If there is an active pending action or confirmation, ALWAYS stay on rule engine
    // to strictly preserve safety and never let an LLM touch confirmations!
    if (ruleEngine.pendingAction != null) {
      final reply = await ruleEngine.handle(cleanText, language: language);
      return _tagOfflineReply(reply);
    }

    // Check in-memory cache
    final cached = _cache[cleanText.toLowerCase()];
    if (cached != null && DateTime.now().isBefore(cached.expiresAt)) {
      return cached.reply;
    }

    // Step 1: Run deterministic Rule Parser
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

    // Step 2: Check if Gemini is enabled, key exists, and rate limit allows
    final enabled = await isGeminiEnabled();
    final key = (await getApiKey())?.trim();
    final hasKey = key != null && key.isNotEmpty;
    final rateLimitPassed = _checkRateLimit();

    if (!enabled || !hasKey || !rateLimitPassed) {
      // Fallback to rule engine (Offline mode)
      final reply = await ruleEngine.handle(cleanText, language: language);
      final isRateLimited = enabled && hasKey && !rateLimitPassed;
      final notice = isRateLimited
          ? (language == VoiceLanguage.tamil
              ? '[AI இலவச வரம்பு எட்டப்பட்டது. ஆஃப்லைன் தகவல்]\n\n'
              : '[AI rate limit reached for free tier. Using offline data]\n\n')
          : '';

      return _tagOfflineReply(
        reply.copyWith(
          text: '$notice${reply.text}',
          spokenText: reply.spokenText,
        ),
        trace: GeminiTrace(
          source: 'rule',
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

    // Step 3: Call Gemini Intent Extractor
    try {
      final allowedIntents = AssistantIntent.values
          .where((i) => i != AssistantIntent.unknown)
          .map((i) => i.name)
          .toList();

      final catalog = products.map((p) => (
        name: p.name,
        unit: p.unit,
        aliases: p.aliases,
      )).toList();

      final geminiResult = await geminiClient.extractIntent(
        transcript: cleanText,
        history: const [],
        pendingClarification: ruleEngine.pendingClarification?.intent.name,
        allowedIntents: allowedIntents,
        catalog: catalog,
      );

      // Step 4: Validate Gemini Output
      final validated = _validateGeminiIntent(geminiResult, products);

      if (validated == null) {
        // Fallback to rule engine
        final reply = await ruleEngine.handle(cleanText, language: language);
        return _tagOfflineReply(
          reply,
          trace: GeminiTrace(
            source: 'gemini_fallback_to_rule',
            geminiCalled: true,
            validated: false,
            rawTranscript: cleanText,
            normalizedText: ruleParseResult.normalizedText,
            ruleIntent: ruleParseResult.intent.name,
            ruleConfidence: ruleParseResult.confidence,
            matchedProduct: ruleParseResult.entities.product?.name,
            geminiCallReason: 'Gemini output rejected by validation gate',
            errorType: 'bad response',
            rejectionReason: 'Invalid intent or invented product rejected',
            latency: stopwatch.elapsed,
          ),
        );
      }

      // Step 5: Feed validated intent into the SAME Dialog Manager and Action Pipeline
      final reply = await _executeValidatedIntent(validated, cleanText, language, products);

      final aiReply = AssistantReply(
        text: reply.text,
        spokenText: reply.spokenText,
        kind: reply.kind,
        actionButtons: reply.actionButtons,
        suggestedChips: reply.suggestedChips,
        parseTrace: GeminiTrace(
          source: 'gemini',
          geminiCalled: true,
          validated: true,
          rawTranscript: cleanText,
          normalizedText: ruleParseResult.normalizedText,
          ruleIntent: validated.intent.name,
          ruleConfidence: validated.confidence,
          matchedProduct: validated.entities.product?.name,
          geminiCallReason: 'Gemini intent validated & executed successfully',
          latency: stopwatch.elapsed,
        ),
        isAiGenerated: true,
        aiBadgeText: '✨ AI',
      );

      _storeInCache(cleanText.toLowerCase(), aiReply);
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
      // Safe fallback to rule engine
      final reply = await ruleEngine.handle(cleanText, language: language);
      return _tagOfflineReply(
        reply,
        trace: GeminiTrace(
          source: 'gemini_error_fallback_to_rule',
          geminiCalled: true,
          validated: false,
          rawTranscript: cleanText,
          normalizedText: ruleParseResult.normalizedText,
          ruleIntent: ruleParseResult.intent.name,
          ruleConfidence: ruleParseResult.confidence,
          matchedProduct: ruleParseResult.entities.product?.name,
          geminiCallReason: 'Gemini exception encountered: $e',
          errorType: errorType,
          rejectionReason: e.toString(),
          latency: stopwatch.elapsed,
        ),
      );
    }
  }

  /// Validates Gemini's extracted intent and entities against real product catalog.
  ParseResult? _validateGeminiIntent(GeminiIntentResult result, List<Product> products) {
    if (result.intent == null || result.confidence < 0.45) return null;

    // Check intent in allowed enum list
    AssistantIntent? matchedIntent;
    for (final intent in AssistantIntent.values) {
      if (intent.name == result.intent) {
        matchedIntent = intent;
        break;
      }
    }
    if (matchedIntent == null || matchedIntent == AssistantIntent.unknown) return null;

    // Check quantity validity: must be positive
    double? quantity = result.quantity;
    if (quantity != null && quantity <= 0) return null;

    // Check product validity against real catalog through ProductMatcher
    Product? matchedProduct;
    if (result.productName != null && result.productName!.isNotEmpty) {
      final matcher = ProductMatcher(products);
      final matchRes = matcher.match(result.productName!);
      if (matchRes.hasMatch) {
        matchedProduct = matchRes.bestMatch;
      } else {
        // REJECT INVENTED PRODUCTS!
        return null;
      }
    }

    final entities = ParsedEntities(
      product: matchedProduct,
      quantity: quantity,
      unit: result.unit ?? matchedProduct?.unit,
      period: result.period,
    );

    return ParseResult(
      rawTranscript: result.rawResponse,
      normalizedText: result.intent!,
      intent: matchedIntent,
      confidence: result.confidence,
      confidenceLevel: ConfidenceLevel.high,
      entities: entities,
    );
  }

  Future<AssistantReply> _executeValidatedIntent(
    ParseResult validated,
    String originalText,
    VoiceLanguage language,
    List<Product> products,
  ) async {
    // If action intent (recordSale, addStock, updateStock), confirmation is strictly mandatory!
    if (validated.intent == AssistantIntent.recordSale ||
        validated.intent == AssistantIntent.addStock ||
        validated.intent == AssistantIntent.updateStock) {
      final product = validated.entities.product;
      final qty = validated.entities.quantity;

      if (product == null) {
        return AssistantReply(
          text: 'Endha product nu sollunga?',
          kind: ReplyKind.clarification,
        );
      }
      if (qty == null) {
        return AssistantReply(
          text: '${product.name} evlo quantity?',
          kind: ReplyKind.clarification,
        );
      }

      // Check stock sufficiency
      if (validated.intent == AssistantIntent.recordSale && product.stock < qty) {
        return AssistantReply(
          text: '${product.name} stock ${product.stock.toInt()} ${product.unit} dhaan irukku. ${qty.toInt()} sell panna mudiyadhu.',
          kind: ReplyKind.error,
        );
      }

      // Prompt confirmation (EXACT template, never rewritten by LLM)
      return ruleEngine.handle('${qty.toInt()} ${product.name} sell', language: language);
    }

    // For query intents, let rule engine generate deterministic result
    final ruleReply = await ruleEngine.handle(originalText, language: language);

    // If open advice question or general query, optionally rewrite with number guard
    if (validated.intent == AssistantIntent.salesTips || validated.intent == AssistantIntent.dailyReport) {
      try {
        final facts = {
          'text': ruleReply.text,
          'extractedNumbers': NumberGuard.extractNumbersFromText(ruleReply.text),
        };

        final rewritten = await geminiClient.rewriteReply(
          draftReply: ruleReply.text,
          verifiedFacts: facts,
          language: language,
        );

        // Run Number Guard
        if (rewritten.trim().isNotEmpty &&
            NumberGuard.validate(text: rewritten, verifiedFacts: facts)) {
          return AssistantReply(
            text: rewritten,
            spokenText: TtsTextHelper.formatForSpeech(rewritten, language),
            localizedText: ruleReply.localizedText,
            kind: ruleReply.kind,
            actionButtons: ruleReply.actionButtons,
            suggestedChips: ruleReply.suggestedChips,
            isAiGenerated: true,
            aiBadgeText: '✨ AI',
          );
        }
      } catch (_) {}
    }

    return ruleReply;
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

  void _storeInCache(String key, AssistantReply reply) {
    _cache[key] = _CacheEntry(reply, DateTime.now().add(const Duration(seconds: 30)));
    // Prune old entries
    if (_cache.length > 50) {
      final now = DateTime.now();
      _cache.removeWhere((_, entry) => now.isAfter(entry.expiresAt));
    }
  }
}
