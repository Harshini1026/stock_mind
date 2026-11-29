import '../../data/database/app_database.dart';
import '../voice/voice_models.dart';

/// 7-day demand forecast result for a single product
class ForecastResult {
  final int productId;
  final String productName;
  final double averageDailySales;
  final int forecastUnitsNext7Days;
  final double trendPercent;
  final String explanation;
  final LocalizedText? localizedExplanation;

  const ForecastResult({
    required this.productId,
    required this.productName,
    required this.averageDailySales,
    required this.forecastUnitsNext7Days,
    required this.trendPercent,
    required this.explanation,
    this.localizedExplanation,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}

/// Best seller aggregated result item
class BestSellerItem {
  final Product product;
  final double unitsSold;
  final double revenue;

  const BestSellerItem({
    required this.product,
    required this.unitsSold,
    required this.revenue,
  });
}

/// Slow mover identification result
class SlowMoverItem {
  final Product product;
  final double weeklySales;
  final double currentStock;
  final double salesPercentageOfStock;
  final String explanation;
  final LocalizedText? localizedExplanation;

  const SlowMoverItem({
    required this.product,
    required this.weeklySales,
    required this.currentStock,
    required this.salesPercentageOfStock,
    required this.explanation,
    this.localizedExplanation,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}

/// Sales period comparison (e.g., today vs yesterday, this week vs last week)
class SalesComparisonResult {
  final double currentAmount;
  final double previousAmount;
  final double difference;
  final double percentChange;
  final bool isUp;
  final bool isNeutral;
  final String explanation;
  final LocalizedText? localizedExplanation;

  const SalesComparisonResult({
    required this.currentAmount,
    required this.previousAmount,
    required this.difference,
    required this.percentChange,
    required this.isUp,
    required this.isNeutral,
    required this.explanation,
    this.localizedExplanation,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}

/// Bundle of all standard time-period comparisons
class PeriodComparisons {
  final SalesComparisonResult todayVsYesterday;
  final SalesComparisonResult thisWeekVsLastWeek;
  final SalesComparisonResult thisMonthVsLastMonth;

  const PeriodComparisons({
    required this.todayVsYesterday,
    required this.thisWeekVsLastWeek,
    required this.thisMonthVsLastMonth,
  });
}

/// Monthly financial & inventory summary
class MonthlyReportResult {
  final int year;
  final int month;
  final double revenue;
  final double cogs;
  final double expensesTotal;
  final double estimatedProfit;
  final List<BestSellerItem> topProducts;
  final String explanation;
  final LocalizedText? localizedExplanation;
  final List<ExpenseCategorySummary> expenseBreakdown;

  const MonthlyReportResult({
    required this.year,
    required this.month,
    required this.revenue,
    required this.cogs,
    required this.expensesTotal,
    required this.estimatedProfit,
    required this.topProducts,
    required this.explanation,
    this.localizedExplanation,
    this.expenseBreakdown = const [],
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}

/// Product quantity sold entry for daily report
class ProductQuantitySold {
  final int productId;
  final String productName;
  final double quantitySold;
  final String unit;
  final double revenue;

  const ProductQuantitySold({
    required this.productId,
    required this.productName,
    required this.quantitySold,
    required this.unit,
    required this.revenue,
  });
}

/// Daily operational business report
class DailyReportResult {
  final DateTime date;
  final double revenue;
  final double cogs;
  final double expenseShare;
  final double estimatedProfit;
  final List<ProductQuantitySold> productsSold;
  final List<Product> lowStockAlerts;
  final List<Product> expiringAlerts;
  final String explanation;
  final LocalizedText? localizedExplanation;
  final int billsCount;

  const DailyReportResult({
    required this.date,
    required this.revenue,
    required this.cogs,
    required this.expenseShare,
    required this.estimatedProfit,
    required this.productsSold,
    required this.lowStockAlerts,
    required this.expiringAlerts,
    required this.explanation,
    this.localizedExplanation,
    this.billsCount = 0,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}

/// Expense aggregate for a single category
class ExpenseCategorySummary {
  final String category;
  final double amount;
  final double percentOfTotal;

  const ExpenseCategorySummary({
    required this.category,
    required this.amount,
    required this.percentOfTotal,
  });
}

/// Growth product with positive trend and high future demand
class GrowthProduct {
  final Product product;
  final double current7DaysUnits;
  final double previous7DaysUnits;
  final double trendPercent;
  final int forecastNext7Days;
  final String explanation;
  final LocalizedText? localizedExplanation;

  const GrowthProduct({
    required this.product,
    required this.current7DaysUnits,
    required this.previous7DaysUnits,
    required this.trendPercent,
    required this.forecastNext7Days,
    required this.explanation,
    this.localizedExplanation,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}

/// A single day's total sales for 7-day trend line chart
class DailySalesPoint {
  final DateTime date;
  final String dayLabel; // e.g. 'Mon', 'Tue'
  final double totalSales;
  final bool isToday;

  const DailySalesPoint({
    required this.date,
    required this.dayLabel,
    required this.totalSales,
    required this.isToday,
  });
}

/// 7-day sales trend line chart data with speech explanation
class SevenDaySalesTrend {
  final List<DailySalesPoint> points;
  final double totalSales;
  final double averageDailySales;
  final DailySalesPoint? highestDay;
  final String explanation;
  final LocalizedText? localizedExplanation;

  const SevenDaySalesTrend({
    required this.points,
    required this.totalSales,
    required this.averageDailySales,
    this.highestDay,
    required this.explanation,
    this.localizedExplanation,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}

/// Demand forecast item for next week
class ProductDemandForecast {
  final Product product;
  final int forecastUnits;
  final double averageDailySales;
  final double trendPercent;
  final double daysOfStockLeft;
  final bool isRising; // trendPercent > 30.0
  final String explanation;
  final LocalizedText? localizedExplanation;

  const ProductDemandForecast({
    required this.product,
    required this.forecastUnits,
    required this.averageDailySales,
    required this.trendPercent,
    required this.daysOfStockLeft,
    required this.isRising,
    required this.explanation,
    this.localizedExplanation,
  });

  String explanationFor(AppLanguage lang) =>
      localizedExplanation?.forLanguage(lang) ?? explanation;
}
