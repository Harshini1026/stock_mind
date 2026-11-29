import 'dart:math';
import '../../data/database/app_database.dart';
import '../assistant/l10n/assistant_strings.dart';
import '../models/reorder_models.dart';
import '../voice/voice_models.dart';
import 'analytics_service.dart';

/// Pure Dart inventory reorder and restocking intelligence service.
/// Calculates when and how much to reorder based on real consumption and supplier lead times.
class ReorderService {
  final AnalyticsService analyticsService;

  const ReorderService({this.analyticsService = const AnalyticsService()});

  /// Analyzes a single product to determine reorder urgency, suggested quantity, and advice.
  ReorderAnalysis evaluateProductReorder(
    Product product,
    List<SaleItem> saleItems,
    List<Sale> sales,
    DateTime now, {
    double? overrideAverageDailySales,
  }) {
    // 1. Check expiry: expired products must NEVER be reordered
    final isExpired = product.expiryDate != null && product.expiryDate!.isBefore(now);
    if (isExpired) {
      return ReorderAnalysis(
        product: product,
        currentStock: product.stock,
        safetyStock: product.safetyStock,
        averageDailySales: 0.0,
        supplierDeliveryDays: product.supplierDeliveryDays,
        expectedStockAtDelivery: product.stock,
        daysOfStockLeft: 0.0,
        needsReorder: false,
        suggestedQuantity: 0,
        urgency: UrgencyLevel.ok,
        estimatedLineCost: 0.0,
        isExpired: true,
        explanation: '${product.name}: Product expired. Reorder seiyyaatheergal, remove from shelf.',
      );
    }

    // 2. Average daily sales
    final avgDaily = overrideAverageDailySales ??
        analyticsService.averageDailySales(product.id, saleItems, sales, now);

    // 3. Expected stock when supplier delivery arrives
    // Expected stock = stock - (averageDailySales x supplierDeliveryDays)
    final deliveryDemand = avgDaily * product.supplierDeliveryDays;
    final expectedStockAtDelivery = product.stock - deliveryDemand;

    // 4. Reorder condition: stock - (averageDailySales x supplierDeliveryDays) <= safetyStock
    // OR if currentStock <= safetyStock already
    final needsReorder = (expectedStockAtDelivery <= product.safetyStock) ||
        (product.stock <= product.safetyStock);

    // 5. Days of stock remaining
    final double daysOfStockLeft;
    if (avgDaily > 0) {
      daysOfStockLeft = product.stock / avgDaily;
    } else {
      daysOfStockLeft = 999.0; // Infinitely safe if no sales
    }

    // 6. Urgency classification
    final UrgencyLevel urgency;
    if (product.stock <= product.safetyStock || daysOfStockLeft <= product.supplierDeliveryDays) {
      urgency = UrgencyLevel.urgent; // Reorder today!
    } else if (needsReorder || daysOfStockLeft <= (product.supplierDeliveryDays + 2)) {
      urgency = UrgencyLevel.soon; // Within 2 days
    } else {
      urgency = UrgencyLevel.ok;
    }

    // 7. Suggested order quantity: (7 days of demand + safetyStock - currentStock), rounded up
    // Never negative
    final rawQty = (7.0 * avgDaily) + product.safetyStock - product.stock;
    int suggestedQty = max(0, rawQty.ceil());
    if (needsReorder && suggestedQty == 0) {
      suggestedQty = 1; // At least order 1 unit if reorder threshold breached
    }

    final estimatedLineCost = suggestedQty * product.costPrice;

    // 8. Generate Tanglish explanation matching rule & prompt example
    // Prompt example: "Sugar: stock 18, daily average 6, supplier delivery 2 days. Naalaiku reorder pannunga."
    final stockInt = product.stock % 1 == 0 ? product.stock.toInt().toString() : product.stock.toStringAsFixed(1);
    final avgInt = avgDaily % 1 == 0 ? avgDaily.toInt().toString() : avgDaily.toStringAsFixed(1);

    LocalizedText localizedExplanation;
    if (urgency == UrgencyLevel.urgent) {
      localizedExplanation = AssistantStrings.reorderUrgent(
        product.name,
        product.stock.toInt(),
        avgDaily.round(),
        product.safetyStock.toInt(),
      );
    } else if (urgency == UrgencyLevel.soon && !needsReorder) {
      localizedExplanation = AssistantStrings.reorderSoon(
        product.name,
        product.stock.toInt(),
        avgDaily.round(),
        product.supplierDeliveryDays,
      );
    } else if (needsReorder) {
      localizedExplanation = LocalizedText(
        en: '${product.name}: stock $stockInt, daily sales $avgInt. Reorder in 2 days ($suggestedQty ${product.unit}).',
        ta: '${product.name}: ஸ்டாக் $stockInt, தினசரி விற்பனை $avgInt. 2 நாட்களில் மறுஆர்டர் செய்யவும் ($suggestedQty ${product.unit}).',
      );
    } else {
      localizedExplanation = AssistantStrings.reorderSafe(
        product.name,
        product.stock.toInt(),
        product.unit,
      );
    }

    return ReorderAnalysis(
      product: product,
      currentStock: product.stock,
      safetyStock: product.safetyStock,
      averageDailySales: avgDaily,
      supplierDeliveryDays: product.supplierDeliveryDays,
      expectedStockAtDelivery: expectedStockAtDelivery,
      daysOfStockLeft: daysOfStockLeft,
      needsReorder: needsReorder,
      suggestedQuantity: suggestedQty,
      urgency: urgency,
      estimatedLineCost: estimatedLineCost,
      isExpired: false,
      explanation: localizedExplanation.en,
      localizedExplanation: localizedExplanation,
    );
  }

  /// Generates consolidated order recommendations for all products needing reorder,
  /// sorted by urgency (urgent first, then soon).
  ReorderSuggestionBatch suggestOrders(
    List<Product> products,
    List<SaleItem> saleItems,
    List<Sale> sales,
    DateTime now,
  ) {
    final analyses = <ReorderAnalysis>[];

    for (final product in products) {
      final analysis = evaluateProductReorder(product, saleItems, sales, now);
      // Include products that either need reorder or are classified as urgent/soon
      if (analysis.needsReorder || analysis.urgency != UrgencyLevel.ok) {
        if (!analysis.isExpired && analysis.suggestedQuantity > 0) {
          analyses.add(analysis);
        }
      }
    }

    // Sort by urgency: urgent (0) > soon (1) > ok (2), then by highest cost
    analyses.sort((a, b) {
      final urgencyCmp = a.urgency.index.compareTo(b.urgency.index);
      if (urgencyCmp != 0) return urgencyCmp;
      return b.estimatedLineCost.compareTo(a.estimatedLineCost);
    });

    final totalCost = analyses.fold<double>(0.0, (sum, item) => sum + item.estimatedLineCost);
    final urgentCount = analyses.where((a) => a.urgency == UrgencyLevel.urgent).length;
    final soonCount = analyses.where((a) => a.urgency == UrgencyLevel.soon).length;

    final LocalizedText localizedExplanation;
    if (analyses.isEmpty) {
      localizedExplanation = AssistantStrings.reorderBatchSafe();
    } else {
      localizedExplanation = AssistantStrings.reorderBatchSummary(
        urgentCount,
        soonCount,
        totalCost.round(),
      );
    }

    return ReorderSuggestionBatch(
      items: analyses,
      totalEstimatedCost: totalCost,
      urgentCount: urgentCount,
      soonCount: soonCount,
      explanation: localizedExplanation.en,
      localizedExplanation: localizedExplanation,
    );
  }
}
