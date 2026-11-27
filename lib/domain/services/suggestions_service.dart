import '../../data/database/app_database.dart';
import '../models/reorder_models.dart';
import '../models/suggestion_models.dart';
import 'analytics_service.dart';
import 'discount_service.dart';
import 'reorder_service.dart';

/// Pure Dart unified business partner recommendation engine.
/// Aggregates inventory reorders, pricing discounts, demand growth, and expiry warnings
/// into a ranked list of prioritized business partner actions with Tanglish advice.
class SuggestionsService {
  final AnalyticsService analyticsService;
  final ReorderService reorderService;
  final DiscountService discountService;

  const SuggestionsService({
    this.analyticsService = const AnalyticsService(),
    this.reorderService = const ReorderService(),
    this.discountService = const DiscountService(),
  });

  /// Generates consolidated and prioritized business suggestions.
  List<BusinessSuggestion> generateSuggestions(
    List<Product> products,
    List<SaleItem> saleItems,
    List<Sale> sales,
    DateTime now, {
    int maxGrowthProducts = 3,
  }) {
    final suggestions = <BusinessSuggestion>[];

    // 1. Reorder Suggestions
    final reorderBatch = reorderService.suggestOrders(products, saleItems, sales, now);
    for (final item in reorderBatch.items) {
      final isUrgent = item.urgency == UrgencyLevel.urgent;
      suggestions.add(BusinessSuggestion(
        id: 'reorder_${item.product.id}',
        type: SuggestionType.reorder,
        priority: isUrgent ? SuggestionPriority.high : SuggestionPriority.medium,
        title: isUrgent
            ? 'Urgent Restock: ${item.product.name}'
            : 'Restock Soon: ${item.product.name}',
        explanation: item.explanation,
        metrics: {
          'currentStock': item.currentStock,
          'safetyStock': item.safetyStock,
          'suggestedQuantity': item.suggestedQuantity,
          'estimatedCost': item.estimatedLineCost,
          'deliveryDays': item.supplierDeliveryDays,
        },
        productId: item.product.id,
      ));
    }

    // 2. Slow Mover Discounts & Capital Unlock
    final discountSummary = discountService.analyzeSlowMovers(products, saleItems, sales, now);
    for (final item in discountSummary.items) {
      if (item.isSafe) {
        suggestions.add(BusinessSuggestion(
          id: 'discount_${item.product.id}',
          type: SuggestionType.slowMoverDiscount,
          priority: SuggestionPriority.medium,
          title: '5% Clearance Discount: ${item.product.name}',
          explanation: item.explanation,
          metrics: {
            'sellingPrice': item.currentPrice,
            'discountedPrice': item.discountedPrice,
            'profitAfter': item.profitPerUnitAfter,
            'marginAfter': item.marginPercentAfter,
            'lockedCapital': item.stockValueLocked,
          },
          productId: item.product.id,
        ));
      } else {
        suggestions.add(BusinessSuggestion(
          id: 'slow_${item.product.id}',
          type: SuggestionType.slowMoverDiscount,
          priority: SuggestionPriority.low,
          title: 'Slow Mover Alert: ${item.product.name}',
          explanation: item.explanation,
          metrics: {
            'sellingPrice': item.currentPrice,
            'costPrice': item.costPrice,
            'lockedCapital': item.stockValueLocked,
            'breakEvenDiscount': item.breakEvenDiscountPercent,
          },
          productId: item.product.id,
        ));
      }
    }

    // 3. Top Growth Products (Stock more because trend is surging)
    final growthProducts = analyticsService.topGrowthProducts(
      products,
      saleItems,
      sales,
      now,
      limit: maxGrowthProducts,
    );
    for (final growth in growthProducts) {
      suggestions.add(BusinessSuggestion(
        id: 'growth_${growth.product.id}',
        type: SuggestionType.growthProduct,
        priority: SuggestionPriority.medium,
        title: 'Demand Surging: ${growth.product.name}',
        explanation: growth.explanation,
        metrics: {
          'trendPercent': growth.trendPercent,
          'forecast7Days': growth.forecastNext7Days,
          'current7DaysUnits': growth.current7DaysUnits,
        },
        productId: growth.product.id,
      ));
    }

    // 4. Expiring Soon Products (Prompt action to avoid dead inventory)
    for (final product in products) {
      if (product.expiryDate == null) continue;
      final daysLeft = product.expiryDate!.difference(now).inDays;

      if (daysLeft < 0) {
        suggestions.add(BusinessSuggestion(
          id: 'expired_${product.id}',
          type: SuggestionType.expiringSoon,
          priority: SuggestionPriority.high,
          title: 'Expired Product: ${product.name}',
          explanation: '${product.name} expire aayiduchu! Shelf-la irundhu udane eduthurunga.',
          metrics: {'daysLeft': daysLeft, 'currentStock': product.stock},
          productId: product.id,
        ));
      } else if (daysLeft <= 3) {
        suggestions.add(BusinessSuggestion(
          id: 'expiring_${product.id}',
          type: SuggestionType.expiringSoon,
          priority: SuggestionPriority.high,
          title: 'Expiring in $daysLeft Days: ${product.name}',
          explanation: '${product.name} innum $daysLeft naal-la expire aagum! '
              'Front shelf-la vachu clearance discount pottu vikka paarkkavum.',
          metrics: {'daysLeft': daysLeft, 'currentStock': product.stock},
          productId: product.id,
        ));
      } else if (daysLeft <= 10) {
        suggestions.add(BusinessSuggestion(
          id: 'expiring_${product.id}',
          type: SuggestionType.expiringSoon,
          priority: SuggestionPriority.medium,
          title: 'Expiring Soon: ${product.name} ($daysLeft days left)',
          explanation: '${product.name} innum $daysLeft naal-la expire aagum. '
              'Fast clearance-ku bundle offer try pannunga.',
          metrics: {'daysLeft': daysLeft, 'currentStock': product.stock},
          productId: product.id,
        ));
      }
    }

    // Sort by priority: high (0) > medium (1) > low (2)
    suggestions.sort((a, b) => a.priority.index.compareTo(b.priority.index));

    return suggestions;
  }
}
