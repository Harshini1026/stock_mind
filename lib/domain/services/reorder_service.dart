import 'dart:math';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../models/reorder_models.dart';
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
    String explanation;
    final stockInt = product.stock % 1 == 0 ? product.stock.toInt().toString() : product.stock.toStringAsFixed(1);
    final avgInt = avgDaily % 1 == 0 ? avgDaily.toInt().toString() : avgDaily.toStringAsFixed(1);

    if (urgency == UrgencyLevel.urgent) {
      explanation = '${product.name}: stock $stockInt, daily average $avgInt, '
          'safety stock ${product.safetyStock.toInt()}. '
          'Udane innaike reorder pannunga ($suggestedQty ${product.unit}).';
    } else if (urgency == UrgencyLevel.soon && !needsReorder) {
      // Reproduce prompt example where stock at delivery is slightly above safety stock today,
      // but will breach safety stock tomorrow (e.g. stock 18, avg 6, del 2, safety 5 => 18-12=6 > 5)
      explanation = '${product.name}: stock $stockInt, daily average $avgInt, '
          'supplier delivery ${product.supplierDeliveryDays} days. Naalaiku reorder pannunga.';
    } else if (needsReorder) {
      explanation = '${product.name}: stock $stockInt, daily average $avgInt. '
          '2 naal-la reorder seiyya vendum ($suggestedQty ${product.unit}).';
    } else {
      explanation = '${product.name}: Stock podhumaana alavu irukku ($stockInt ${product.unit}).';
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
      explanation: explanation,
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

    final formattedCost = CurrencyFormatter.format(totalCost);
    final String explanation;
    if (analyses.isEmpty) {
      explanation = 'Ella products-um safe stock level-la irukku. Ippo reorder theva illa.';
    } else {
      explanation = '$urgentCount products udane reorder theva, $soonCount products seekiram theva. '
          'Total estimated cost: $formattedCost.';
    }

    return ReorderSuggestionBatch(
      items: analyses,
      totalEstimatedCost: totalCost,
      urgentCount: urgentCount,
      soonCount: soonCount,
      explanation: explanation,
    );
  }
}
