/// Typed error reasons for Gemini API operations.
enum GeminiErrorType {
  noKey,
  offline,
  quotaExceeded,
  timeout,
  badResponse,
  other,
}

/// Typed exception for Gemini API failures.
class GeminiException implements Exception {
  final GeminiErrorType type;
  final String message;
  final int? statusCode;

  const GeminiException(this.type, this.message, [this.statusCode]);

  @override
  String toString() => 'GeminiException($type, status: $statusCode): $message';
}

/// Structured result extracted by Gemini in JSON mode.
class GeminiIntentResult {
  final String? intent;
  final String? productName;
  final double? quantity;
  final String? unit;
  final String? period;
  final double confidence;
  final String? clarificationQuestion;
  final String rawResponse;

  const GeminiIntentResult({
    this.intent,
    this.productName,
    this.quantity,
    this.unit,
    this.period,
    this.confidence = 0.0,
    this.clarificationQuestion,
    this.rawResponse = '',
  });

  factory GeminiIntentResult.fromJson(Map<String, dynamic> json, String raw) {
    double? parseNum(dynamic val) {
      if (val is num) return val.toDouble();
      if (val is String) return double.tryParse(val);
      return null;
    }

    return GeminiIntentResult(
      intent: json['intent'] as String?,
      productName: json['productName'] as String?,
      quantity: parseNum(json['quantity']),
      unit: json['unit'] as String?,
      period: json['period'] as String?,
      confidence: parseNum(json['confidence']) ?? 0.5,
      clarificationQuestion: json['clarificationQuestion'] as String?,
      rawResponse: raw,
    );
  }

  @override
  String toString() =>
      'GeminiIntentResult(intent: $intent, product: $productName, qty: $quantity, conf: $confidence)';
}

/// Audit trace for developer inspectability.
class GeminiTrace {
  final String source; // 'rule' or 'gemini'
  final bool geminiCalled;
  final bool validated;
  final String? rejectionReason;
  final Duration latency;
  final bool numberGuardReplaced;
  final String? promptSummary;

  const GeminiTrace({
    required this.source,
    required this.geminiCalled,
    this.validated = false,
    this.rejectionReason,
    this.latency = Duration.zero,
    this.numberGuardReplaced = false,
    this.promptSummary,
  });

  @override
  String toString() {
    return 'Source: $source, GeminiCalled: $geminiCalled, Validated: $validated, GuardReplaced: $numberGuardReplaced, Latency: ${latency.inMilliseconds}ms';
  }
}
