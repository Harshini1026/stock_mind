import '../../data/database/app_database.dart';
import '../voice/voice_models.dart';

/// Urgency level for inventory restocking
enum UrgencyLevel {
  urgent, // Reorder today! (stock <= safety stock or days left <= delivery days)
  soon,   // Reorder within 2 days
  ok,     // Stock healthy
}

/// Detailed reorder analysis for a single product
class ReorderAnalysis {
  final Product product;
  final double currentStock;
  final double safetyStock;
  final double averageDailySales;
  final int supplierDeliveryDays;
  final double expectedStockAtDelivery;
  final double daysOfStockLeft;
  final bool needsReorder;
  final int suggestedQuantity;
  final UrgencyLevel urgency;
  final double estimatedLineCost;
  final bool isExpired;
  final String explanation;
  final LocalizedText? localizedExplanation;

  const ReorderAnalysis({
    required this.product,
    required this.currentStock,
    required this.safetyStock,
    required this.averageDailySales,
    required this.supplierDeliveryDays,
    required this.expectedStockAtDelivery,
    required this.daysOfStockLeft,
    required this.needsReorder,
    required this.suggestedQuantity,
    required this.urgency,
    required this.estimatedLineCost,
    required this.isExpired,
    required this.explanation,
    this.localizedExplanation,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}

/// Batch of reorder suggestions ready for review or purchase draft creation
class ReorderSuggestionBatch {
  final List<ReorderAnalysis> items;
  final double totalEstimatedCost;
  final int urgentCount;
  final int soonCount;
  final String explanation;
  final LocalizedText? localizedExplanation;

  const ReorderSuggestionBatch({
    required this.items,
    required this.totalEstimatedCost,
    required this.urgentCount,
    required this.soonCount,
    required this.explanation,
    this.localizedExplanation,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}
