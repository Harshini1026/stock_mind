import '../../../data/database/app_database.dart';
import '../nlp/multi_item_parser.dart';
import '../nlp/product_matcher.dart';

enum AssistantIntent {
  recordSale,
  addStock,
  updateStock,
  todaySales,
  monthlyProfit,
  periodComparison,
  bestSeller,
  slowMovers,
  lowStock,
  expiringProducts,
  whatToOrder,
  salesTips,
  createPurchaseDraft,
  approveDraft,
  discardDraft,
  createBill,
  dailyReport,
  productStock,
  confirmYes,
  confirmNo,
  cancel,
  help,
  unknown,
}

enum ConfidenceLevel {
  high, // >= 0.75: Execute directly
  medium, // 0.45 - 0.74: Ask clarifying question
  low, // < 0.45: Help fallback
}

class ParsedEntities {
  final Product? product;
  final double? quantity;
  final String? unit;
  final String? period;
  final String? comparisonPeriod;
  final bool isComparison;
  final bool productAmbiguity;
  final List<ProductMatchCandidate> productCandidates;
  final List<ParsedBillItem>? billItems;
  final int? draftId;

  const ParsedEntities({
    this.product,
    this.quantity,
    this.unit,
    this.period,
    this.comparisonPeriod,
    this.isComparison = false,
    this.productAmbiguity = false,
    this.productCandidates = const [],
    this.billItems,
    this.draftId,
  });

  @override
  String toString() {
    return 'Product: ${product?.name}, Qty: $quantity, Unit: $unit, Period: $period, Comp: $comparisonPeriod, Ambig: $productAmbiguity';
  }
}

class IntentScore {
  final AssistantIntent intent;
  final double score;

  const IntentScore(this.intent, this.score);

  @override
  String toString() => '${intent.name}: ${score.toStringAsFixed(2)}';
}

class ParseResult {
  final String rawTranscript;
  final String normalizedText;
  final AssistantIntent intent;
  final double confidence;
  final ConfidenceLevel confidenceLevel;
  final ParsedEntities entities;
  final List<IntentScore> alternativeIntents;
  final List<ProductMatchCandidate> matchedCandidates;

  const ParseResult({
    required this.rawTranscript,
    required this.normalizedText,
    required this.intent,
    required this.confidence,
    required this.confidenceLevel,
    required this.entities,
    this.alternativeIntents = const [],
    this.matchedCandidates = const [],
  });

  @override
  String toString() {
    return 'Intent: ${intent.name} (${(confidence * 100).toStringAsFixed(1)}%) [$confidenceLevel]\n'
        'Entities: $entities';
  }
}
