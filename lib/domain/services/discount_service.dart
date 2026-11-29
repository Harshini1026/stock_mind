import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../assistant/l10n/assistant_strings.dart';
import '../models/discount_models.dart';
import '../voice/voice_models.dart';
import 'analytics_service.dart';

/// Pure Dart discount calculation and profit-safety verification service.
/// Evaluates slow-moving inventory to liquidate locked capital without selling below cost.
class DiscountService {
  final AnalyticsService analyticsService;

  const DiscountService({this.analyticsService = const AnalyticsService()});

  /// Evaluates whether a discount (default 5%) is safe for a given product.
  /// Enforces that the discounted price must strictly stay above cost price.
  SlowMoverDiscount evaluateDiscount(
    Product product, {
    double discountPercent = 5.0,
  }) {
    final currentPrice = product.sellingPrice;
    final costPrice = product.costPrice;

    // Discounted price
    final discountFraction = discountPercent / 100.0;
    final discountedPrice = currentPrice * (1.0 - discountFraction);

    // Unit profit calculations
    final profitBefore = currentPrice - costPrice;
    final profitAfter = discountedPrice - costPrice;

    // Margin percentages
    final marginBefore = currentPrice > 0 ? (profitBefore / currentPrice) * 100.0 : 0.0;
    final marginAfter = discountedPrice > 0 ? (profitAfter / discountedPrice) * 100.0 : 0.0;

    // Break-even discount percent: where selling price equals cost price
    final breakEvenDiscount = currentPrice > 0 ? ((currentPrice - costPrice) / currentPrice) * 100.0 : 0.0;

    // Safe ONLY if discounted price stays above cost price
    final isSafe = discountedPrice > costPrice && profitAfter > 0;

    // Capital locked up in this stock
    final stockValueLocked = product.stock * costPrice;

    final LocalizedText localizedExplanation;
    if (isSafe) {
      localizedExplanation = AssistantStrings.discountSafe(
        product.name,
        discountPercent.toInt(),
        currentPrice.toInt(),
        discountedPrice.toInt(),
        marginAfter.round(),
      );
    } else {
      localizedExplanation = AssistantStrings.discountUnsafe(
        product.name,
        breakEvenDiscount.floor(),
        currentPrice.toInt(),
        costPrice.toInt(),
      );
    }

    return SlowMoverDiscount(
      product: product,
      currentPrice: currentPrice,
      costPrice: costPrice,
      discountPercent: discountPercent,
      discountedPrice: discountedPrice,
      profitPerUnitBefore: profitBefore,
      profitPerUnitAfter: profitAfter,
      marginPercentBefore: marginBefore,
      marginPercentAfter: marginAfter,
      breakEvenDiscountPercent: breakEvenDiscount,
      isSafe: isSafe,
      stockValueLocked: stockValueLocked,
      explanation: localizedExplanation.en,
      localizedExplanation: localizedExplanation,
    );
  }

  /// Analyzes all slow movers in the inventory and evaluates discount safety for each.
  DiscountAnalysisSummary analyzeSlowMovers(
    List<Product> products,
    List<SaleItem> saleItems,
    List<Sale> sales,
    DateTime now, {
    double discountPercent = 5.0,
  }) {
    final slowMoversList = analyticsService.slowMovers(products, saleItems, sales, now);

    final items = <SlowMoverDiscount>[];
    for (final sm in slowMoversList) {
      final analysis = evaluateDiscount(sm.product, discountPercent: discountPercent);
      items.add(analysis);
    }

    // Sort by highest capital locked up first
    items.sort((a, b) => b.stockValueLocked.compareTo(a.stockValueLocked));

    final totalLocked = items.fold<double>(0.0, (sum, i) => sum + i.stockValueLocked);
    final safeCount = items.where((i) => i.isSafe).length;

    final formattedLocked = CurrencyFormatter.format(totalLocked);
    final LocalizedText localizedExplanation;
    if (items.isEmpty) {
      localizedExplanation = const LocalizedText(
        en: 'No slow moving products. Inventory turnover is healthy.',
        ta: 'மெதுவாக விற்கும் பொருட்கள் எதுவும் இல்லை. ஸ்டாக் சுழற்சி ஆரோக்கியமாக உள்ளது.',
      );
    } else {
      localizedExplanation = LocalizedText(
        en: '${items.length} slow moving products with $formattedLocked locked capital. $safeCount products safe for ${discountPercent.toInt()}% discount.',
        ta: '${items.length} மெதுவாக விற்கும் பொருட்களில் மொத்தம் $formattedLocked முடங்கியுள்ளது. $safeCount பொருட்களுக்கு ${discountPercent.toInt()}% தள்ளுபடி பாதுகாப்பானது.',
      );
    }

    return DiscountAnalysisSummary(
      items: items,
      totalValueLocked: totalLocked,
      safeDiscountCount: safeCount,
      explanation: localizedExplanation.en,
      localizedExplanation: localizedExplanation,
    );
  }
}
