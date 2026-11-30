/// Typed error reasons for Gemini API operations.
enum GeminiErrorType {
  noKey,
  offline,
  quotaExceeded,
  modelNotFound,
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

/// Audit trace for developer inspectability and diagnostics.
class GeminiTrace {
  final String source; // 'rule' or 'gemini' or 'offline_router'
  final bool geminiCalled;
  final bool validated;
  final String? rejectionReason;
  final Duration latency;
  final bool numberGuardReplaced;
  final String? promptSummary;

  // Comprehensive diagnostic trace fields
  final String rawTranscript;
  final String normalizedText;
  final String ruleIntent;
  final double ruleConfidence;
  final String? matchedProduct;
  final double? productScore;
  final String? geminiCallReason;
  final String? errorType;
  final int? snapshotSize;

  const GeminiTrace({
    required this.source,
    required this.geminiCalled,
    this.validated = false,
    this.rejectionReason,
    this.latency = Duration.zero,
    this.numberGuardReplaced = false,
    this.promptSummary,
    this.rawTranscript = '',
    this.normalizedText = '',
    this.ruleIntent = '',
    this.ruleConfidence = 0.0,
    this.matchedProduct,
    this.productScore,
    this.geminiCallReason,
    this.errorType,
    this.snapshotSize,
  });

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln('• Source: $source (Gemini called: $geminiCalled)');
    if (geminiCallReason != null) {
      buffer.writeln('• AI Routing: $geminiCallReason');
    }
    if (rawTranscript.isNotEmpty) {
      buffer.writeln('• Transcript: "$rawTranscript"');
    }
    if (normalizedText.isNotEmpty) {
      buffer.writeln('• Normalized: "$normalizedText"');
    }
    if (ruleIntent.isNotEmpty) {
      buffer.writeln('• Rule Intent: $ruleIntent (${(ruleConfidence * 100).toStringAsFixed(1)}%)');
    }
    if (matchedProduct != null) {
      final scoreStr = productScore != null ? ' [score: ${productScore!.toStringAsFixed(2)}]' : '';
      buffer.writeln('• Product Match: "$matchedProduct"$scoreStr');
    }
    if (snapshotSize != null && snapshotSize! > 0) {
      buffer.writeln('• Snapshot Size: $snapshotSize B (${(snapshotSize! / 1024).toStringAsFixed(2)} KB)');
    }
    if (errorType != null) {
      buffer.writeln('• Error: $errorType');
    }
    if (rejectionReason != null) {
      buffer.writeln('• Note: $rejectionReason');
    }
    if (numberGuardReplaced) {
      buffer.writeln('• Number Guard: Triggered & Replaced');
    }
    buffer.write('• Latency: ${latency.inMilliseconds}ms');
    return buffer.toString();
  }
}
