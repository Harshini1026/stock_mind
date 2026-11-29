import '../../data/database/app_database.dart';
import '../voice/voice_models.dart';

/// Slow-mover discount evaluation and capital safety analysis
class SlowMoverDiscount {
  final Product product;
  final double currentPrice;
  final double costPrice;
  final double discountPercent;
  final double discountedPrice;
  final double profitPerUnitBefore;
  final double profitPerUnitAfter;
  final double marginPercentBefore;
  final double marginPercentAfter;
  final double breakEvenDiscountPercent;
  final bool isSafe;
  final double stockValueLocked;
  final String explanation;
  final LocalizedText? localizedExplanation;

  const SlowMoverDiscount({
    required this.product,
    required this.currentPrice,
    required this.costPrice,
    required this.discountPercent,
    required this.discountedPrice,
    required this.profitPerUnitBefore,
    required this.profitPerUnitAfter,
    required this.marginPercentBefore,
    required this.marginPercentAfter,
    required this.breakEvenDiscountPercent,
    required this.isSafe,
    required this.stockValueLocked,
    required this.explanation,
    this.localizedExplanation,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}

/// Aggregated discount analysis summary for all identified slow movers
class DiscountAnalysisSummary {
  final List<SlowMoverDiscount> items;
  final double totalValueLocked;
  final int safeDiscountCount;
  final String explanation;
  final LocalizedText? localizedExplanation;

  const DiscountAnalysisSummary({
    required this.items,
    required this.totalValueLocked,
    required this.safeDiscountCount,
    required this.explanation,
    this.localizedExplanation,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}
