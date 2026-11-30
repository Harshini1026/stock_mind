import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../core/ai_config.dart';
import '../../domain/voice/voice_models.dart';
import 'gemini_models.dart';

/// Abstract client interface for Gemini AI operations.
abstract class GeminiClient {
  /// Tests connection with an API key. Returns true if successful or throws typed [GeminiException].
  Future<bool> testConnection(String apiKey, {String? model});

  /// Extracts structured intent and entities from speech transcript.
  Future<GeminiIntentResult> extractIntent({
    required String transcript,
    required List<ChatMessage> history,
    required String? pendingClarification,
    required List<String> allowedIntents,
    required List<({String name, String unit, String aliases})> catalog,
  });

  /// Rewrites a computed deterministic template reply into friendly localized speech.
  Future<String> rewriteReply({
    required String draftReply,
    required Map<String, dynamic> verifiedFacts,
    AppLanguage language = AppLanguage.english,
  });

  /// Answers open advice questions grounded solely in verified facts.
  Future<String> answerOpenQuestion({
    required String question,
    required Map<String, dynamic> verifiedFacts,
    AppLanguage language = AppLanguage.english,
  });
}

/// Production implementation of GeminiClient using plain HTTPS REST.
class HttpGeminiClient implements GeminiClient {
  final Future<String?> Function() getApiKey;
  final Future<String?> Function()? getModelName;
  final http.Client _httpClient;

  HttpGeminiClient({
    required this.getApiKey,
    this.getModelName,
    http.Client? httpClient,
  })  : _httpClient = httpClient ?? http.Client();

  Future<Uri> _buildEndpoint(String apiKey, {String? overrideModel}) async {
    final model = overrideModel ??
        (getModelName != null ? await getModelName!() : null) ??
        AiConfig.geminiModel;
    return Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
    );
  }

  @override
  Future<bool> testConnection(String apiKey, {String? model}) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      throw const GeminiException(GeminiErrorType.noKey, 'API key is empty.');
    }

    final url = await _buildEndpoint(cleanKey, overrideModel: model);
    final payload = {
      'contents': [
        {
          'parts': [
            {'text': 'Ping'}
          ]
        }
      ]
    };

    try {
      final response = await _postWithRetry(url, payload);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }
      _handleHttpError(response);
      return false;
    } catch (e) {
      if (e is GeminiException) rethrow;
      throw _mapGeneralException(e);
    }
  }

  @override
  Future<GeminiIntentResult> extractIntent({
    required String transcript,
    required List<ChatMessage> history,
    required String? pendingClarification,
    required List<String> allowedIntents,
    required List<({String name, String unit, String aliases})> catalog,
  }) async {
    final key = await _requireKey();
    final url = await _buildEndpoint(key);

    final catalogSummary = catalog.map((p) => '${p.name} (aliases: ${p.aliases}, unit: ${p.unit})').join('\n');

    final recentTurns = history.take(2).map((m) => '${m.role.name}: ${m.text}').join('\n');

    final systemPrompt = '''
You are an intent extractor for StockMind, an Indian grocery shop app.
Note: The user may speak in English, Tamil (Tamil script), Tanglish (Latin letters), or a mixture. Intent and entities are language-independent.
Convert the user spoken transcript into a single JSON object.

Allowed intents:
${allowedIntents.join(', ')}

Product catalog (ONLY match against these real products, never invent products):
$catalogSummary

Recent conversation:
$recentTurns

Pending clarification:
${pendingClarification ?? 'None'}

User Transcript: "$transcript"

Output strictly a JSON object with:
- "intent": one of the allowed intents, or "unknown"
- "productName": exact product name from catalog, or null
- "quantity": positive number sold or added, or null
- "unit": unit (packet, kg, litre, piece), or null
- "period": "today", "yesterday", "month", "week", or null
- "confidence": number between 0.0 and 1.0
- "clarificationQuestion": short question if product or quantity is ambiguous/missing, else null
''';

    final payload = {
      'contents': [
        {
          'parts': [
            {'text': systemPrompt}
          ]
        }
      ],
      'generationConfig': {
        'response_mime_type': 'application/json',
        'temperature': 0.1,
      }
    };

    final response = await _postWithRetry(url, payload);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _handleHttpError(response);
    }

    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = body['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        throw const GeminiException(GeminiErrorType.badResponse, 'No response candidate returned');
      }

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List?;
      final text = parts?.first?['text'] as String?;
      if (text == null || text.trim().isEmpty) {
        throw const GeminiException(GeminiErrorType.badResponse, 'Empty text returned');
      }

      final parsedJson = jsonDecode(text) as Map<String, dynamic>;
      return GeminiIntentResult.fromJson(parsedJson, text);
    } catch (e) {
      if (e is GeminiException) rethrow;
      throw GeminiException(GeminiErrorType.badResponse, 'JSON parsing error: $e');
    }
  }

  @override
  Future<String> rewriteReply({
    required String draftReply,
    required Map<String, dynamic> verifiedFacts,
    AppLanguage language = AppLanguage.english,
  }) async {
    final key = await _requireKey();
    final url = await _buildEndpoint(key);

    final factsJson = jsonEncode(verifiedFacts);

    final languageInstruction = switch (language) {
      AppLanguage.english => 'English only. Use standard conversational English.',
      AppLanguage.tamil => 'Spoken colloquial Tamil only in Tamil script (தமிழ் எழுத்துகளில் எளிய பேச்சுத் தமிழ்). Do NOT use English letters or formal classical Tamil.',
    };

    final prompt = '''
Draft response: "$draftReply"
Verified facts: $factsJson

Rules:
1. Language requirement: Output strictly in $languageInstruction.
2. Number requirement: All numbers, currency and counts MUST be Western digits 0-9 only (e.g. 5, 8500, never Tamil numerals or words). Keep all numbers EXACTLY as in verified facts. Do NOT invent, round, calculate, or add any numbers not present in facts.
3. Product names: Keep product names EXACTLY as stored in catalog (do not translate product names).
4. Output at most 2 short sentences suitable for a small grocery shop owner in India. Plain text only, no markdown, no quotes.
''';

    final payload = {
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.2,
      }
    };

    final response = await _postWithRetry(url, payload);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _handleHttpError(response);
    }

    return _extractText(response.body);
  }

  @override
  Future<String> answerOpenQuestion({
    required String question,
    required Map<String, dynamic> verifiedFacts,
    AppLanguage language = AppLanguage.english,
  }) async {
    final key = await _requireKey();
    final url = await _buildEndpoint(key);

    final factsJson = jsonEncode(verifiedFacts);

    final languageInstruction = switch (language) {
      AppLanguage.english => 'English only.',
      AppLanguage.tamil => 'Spoken colloquial Tamil only in Tamil script (தமிழ் எழுத்துகள்).',
    };

    final prompt = '''
Shop owner asks: "$question"
Verified facts from shop inventory & sales data:
$factsJson

Rules:
1. Language requirement: Output strictly in $languageInstruction.
2. Number requirement: All numbers must be Western digits 0-9 only. Ground all facts strictly in the verified facts above. Do NOT invent new numbers or percentages.
3. Product names: Keep product names unchanged.
4. Output at most 2 short, practical sentences. Plain text only.
''';

    final payload = {
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.3,
      }
    };

    final response = await _postWithRetry(url, payload);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _handleHttpError(response);
    }

    return _extractText(response.body);
  }

  Future<String> _requireKey() async {
    final key = (await getApiKey())?.trim();
    if (key == null || key.isEmpty) {
      throw const GeminiException(GeminiErrorType.noKey, 'No Gemini API key configured.');
    }
    return key;
  }

  Future<http.Response> _postWithRetry(Uri url, Map<String, dynamic> payload) async {
    int attempts = 0;
    while (attempts <= AiConfig.maxRetries) {
      attempts++;
      try {
        final response = await _httpClient
            .post(
              url,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(payload),
            )
            .timeout(AiConfig.requestTimeout);

        // If 5xx server error and retry remaining, retry
        if (response.statusCode >= 500 && attempts <= AiConfig.maxRetries) {
          await Future.delayed(const Duration(milliseconds: 500));
          continue;
        }

        return response;
      } on TimeoutException {
        if (attempts <= AiConfig.maxRetries) {
          continue;
        }
        throw const GeminiException(GeminiErrorType.timeout, 'Gemini request timed out (4s).');
      } on SocketException catch (e) {
        if (attempts <= AiConfig.maxRetries) {
          continue;
        }
        throw GeminiException(GeminiErrorType.offline, 'Device offline or network error: $e');
      } on http.ClientException catch (e) {
        if (attempts <= AiConfig.maxRetries) {
          continue;
        }
        throw GeminiException(GeminiErrorType.offline, 'Network error: $e');
      } catch (e) {
        if (e is GeminiException) rethrow;
        throw _mapGeneralException(e);
      }
    }
    throw const GeminiException(GeminiErrorType.other, 'Request failed after retry.');
  }

  String _extractText(String responseBody) {
    try {
      final body = jsonDecode(responseBody) as Map<String, dynamic>;
      final candidates = body['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        throw const GeminiException(GeminiErrorType.badResponse, 'No text candidate in response');
      }

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List?;
      final text = parts?.first?['text'] as String?;
      if (text == null || text.trim().isEmpty) {
        throw const GeminiException(GeminiErrorType.badResponse, 'Empty text returned');
      }

      return text.trim();
    } catch (e) {
      if (e is GeminiException) rethrow;
      throw GeminiException(GeminiErrorType.badResponse, 'Failed to extract text: $e');
    }
  }

  void _handleHttpError(http.Response response) {
    if (response.statusCode == 429) {
      throw const GeminiException(
        GeminiErrorType.quotaExceeded,
        'Gemini API quota or rate limit exceeded (HTTP 429). Offline mode will be used.',
        429,
      );
    }
    if (response.statusCode == 404 ||
        response.body.contains('NOT_FOUND') ||
        response.body.contains('models/')) {
      throw const GeminiException(
        GeminiErrorType.modelNotFound,
        'Model not found (HTTP 404). Please change the model name in AI settings.',
        404,
      );
    }
    if (response.statusCode == 400 || response.statusCode == 401 || response.statusCode == 403) {
      throw GeminiException(
        GeminiErrorType.badResponse,
        'Gemini API key invalid or bad request (HTTP ${response.statusCode}).',
        response.statusCode,
      );
    }
    throw GeminiException(
      GeminiErrorType.badResponse,
      'Gemini API error (HTTP ${response.statusCode}).',
      response.statusCode,
    );
  }

  GeminiException _mapGeneralException(dynamic error) {
    if (error is SocketException || error is http.ClientException) {
      return GeminiException(GeminiErrorType.offline, 'Network unavailable: $error');
    }
    if (error is TimeoutException) {
      return const GeminiException(GeminiErrorType.timeout, 'Request timed out.');
    }
    return GeminiException(GeminiErrorType.other, error.toString());
  }
}
