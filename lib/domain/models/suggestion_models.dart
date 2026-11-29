import '../voice/voice_models.dart';

/// Priority for action items
enum SuggestionPriority {
  high,   // Urgent reorder, immediate expiry clearance
  medium, // Restock soon, safe discount, growth opportunity
  low,    // Unsafe discount warning, informational
}

/// Category of business insight/recommendation
enum SuggestionType {
  reorder,
  slowMoverDiscount,
  growthProduct,
  expiringSoon,
}

/// Unified, actionable business partner suggestion
class BusinessSuggestion {
  final String id;
  final SuggestionType type;
  final SuggestionPriority priority;
  final String title;
  final String explanation;
  final LocalizedText? localizedTitle;
  final LocalizedText? localizedExplanation;
  final Map<String, dynamic> metrics;
  final int? productId;

  const BusinessSuggestion({
    required this.id,
    required this.type,
    required this.priority,
    required this.title,
    required this.explanation,
    this.localizedTitle,
    this.localizedExplanation,
    this.metrics = const {},
    this.productId,
  });

  String titleFor(AppLanguage lang) =>
      localizedTitle?.forLanguage(lang) ?? title;

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}
