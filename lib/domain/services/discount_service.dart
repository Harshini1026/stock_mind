import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../models/discount_models.dart';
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

    final String explanation;
    if (isSafe) {
      explanation = '${product.name}: ${discountPercent.toInt()}% discount pota selling price '
          '${CurrencyFormatter.format(discountedPrice)}, '
          'profit per unit ${CurrencyFormatter.format(profitAfter)} '
          '(${marginAfter.toStringAsFixed(1)}% margin). Safe to discount!';
    } else {
      explanation = 'Margin romba kammi, discount venaam. '
          '${discountPercent.toInt()}% discount pota cost price vida kammi aagum '
          '(Break-even discount: ${breakEvenDiscount.toStringAsFixed(1)}%).';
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
      explanation: explanation,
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
    final String explanation;
    if (items.isEmpty) {
      explanation = 'Slow moving products edhum illa. Inventory flow nalla irukku.';
    } else {
      explanation = '${items.length} slow moving products-la motham $formattedLocked capital lock aagi irukku. '
          '$safeCount products-ku ${discountPercent.toInt()}% discount safe.';
    }

    return DiscountAnalysisSummary(
      items: items,
      totalValueLocked: totalLocked,
      safeDiscountCount: safeCount,
      explanation: explanation,
    );
  }
}
