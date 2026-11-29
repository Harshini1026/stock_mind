import '../../data/database/app_database.dart';
import '../assistant/l10n/assistant_strings.dart';
import '../models/reorder_models.dart';
import '../models/suggestion_models.dart';
import '../voice/voice_models.dart';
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
      final locTitle = LocalizedText(
        en: isUrgent ? 'Urgent Restock: ${item.product.name}' : 'Restock Soon: ${item.product.name}',
        ta: isUrgent ? 'உடனடி இருப்பு தேவை: ${item.product.name}' : 'விரைவில் இருப்பு தேவை: ${item.product.name}',
      );
      suggestions.add(BusinessSuggestion(
        id: 'reorder_${item.product.id}',
        type: SuggestionType.reorder,
        priority: isUrgent ? SuggestionPriority.high : SuggestionPriority.medium,
        title: locTitle.en,
        explanation: item.localizedExplanation?.en ?? item.explanation,
        localizedTitle: locTitle,
        localizedExplanation: item.localizedExplanation,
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
        final locTitle = LocalizedText(
          en: '5% Clearance Discount: ${item.product.name}',
          ta: '5% விற்பனை தள்ளுபடி: ${item.product.name}',
        );
        suggestions.add(BusinessSuggestion(
          id: 'discount_${item.product.id}',
          type: SuggestionType.slowMoverDiscount,
          priority: SuggestionPriority.medium,
          title: locTitle.en,
          explanation: item.localizedExplanation?.en ?? item.explanation,
          localizedTitle: locTitle,
          localizedExplanation: item.localizedExplanation,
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
        final locTitle = LocalizedText(
          en: 'Slow Mover Alert: ${item.product.name}',
          ta: 'மெதுவாக விற்கும் பொருள்: ${item.product.name}',
        );
        suggestions.add(BusinessSuggestion(
          id: 'slow_${item.product.id}',
          type: SuggestionType.slowMoverDiscount,
          priority: SuggestionPriority.low,
          title: locTitle.en,
          explanation: item.localizedExplanation?.en ?? item.explanation,
          localizedTitle: locTitle,
          localizedExplanation: item.localizedExplanation,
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
      final locTitle = LocalizedText(
        en: 'Demand Surging: ${growth.product.name}',
        ta: 'விற்பனை தேவை அதிகரிப்பு: ${growth.product.name}',
      );
      suggestions.add(BusinessSuggestion(
        id: 'growth_${growth.product.id}',
        type: SuggestionType.growthProduct,
        priority: SuggestionPriority.medium,
        title: locTitle.en,
        explanation: growth.localizedExplanation?.en ?? growth.explanation,
        localizedTitle: locTitle,
        localizedExplanation: growth.localizedExplanation,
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
        final locTitle = LocalizedText(
          en: 'Expired Product: ${product.name}',
          ta: 'காலாவதியான பொருள்: ${product.name}',
        );
        final locExp = AssistantStrings.expiredProductAlert(product.name);
        suggestions.add(BusinessSuggestion(
          id: 'expired_${product.id}',
          type: SuggestionType.expiringSoon,
          priority: SuggestionPriority.high,
          title: locTitle.en,
          explanation: locExp.en,
          localizedTitle: locTitle,
          localizedExplanation: locExp,
          metrics: {'daysLeft': daysLeft, 'currentStock': product.stock},
          productId: product.id,
        ));
      } else if (daysLeft <= 3) {
        final locTitle = LocalizedText(
          en: 'Expiring in $daysLeft Days: ${product.name}',
          ta: '$daysLeft நாட்களில் காலாவதி: ${product.name}',
        );
        final locExp = AssistantStrings.expiringProductAlert(product.name, daysLeft);
        suggestions.add(BusinessSuggestion(
          id: 'expiring_${product.id}',
          type: SuggestionType.expiringSoon,
          priority: SuggestionPriority.high,
          title: locTitle.en,
          explanation: locExp.en,
          localizedTitle: locTitle,
          localizedExplanation: locExp,
          metrics: {'daysLeft': daysLeft, 'currentStock': product.stock},
          productId: product.id,
        ));
      } else if (daysLeft <= 10) {
        final locTitle = LocalizedText(
          en: 'Expiring Soon: ${product.name} ($daysLeft days left)',
          ta: 'விரைவில் காலாவதி: ${product.name} (இன்னும் $daysLeft நாட்கள்)',
        );
        final locExp = AssistantStrings.expiringProductAlert(product.name, daysLeft);
        suggestions.add(BusinessSuggestion(
          id: 'expiring_${product.id}',
          type: SuggestionType.expiringSoon,
          priority: SuggestionPriority.medium,
          title: locTitle.en,
          explanation: locExp.en,
          localizedTitle: locTitle,
          localizedExplanation: locExp,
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
