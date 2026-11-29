import '../../data/database/app_database.dart';

/// Represents a category's share of sales revenue and volume within a given period.
class CategorySalesShare {
  final String category;
  final double totalRevenue;
  final double percentage;
  final double totalQuantity;

  const CategorySalesShare({
    required this.category,
    required this.totalRevenue,
    required this.percentage,
    required this.totalQuantity,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategorySalesShare &&
          runtimeType == other.runtimeType &&
          category == other.category &&
          totalRevenue == other.totalRevenue &&
          percentage == other.percentage;

  @override
  int get hashCode => category.hashCode ^ totalRevenue.hashCode;
}

/// Pure Dart helper to compute category sales shares deterministically.
class CategorySalesCalculator {
  const CategorySalesCalculator._();

  /// Computes category revenue shares given lists of [saleItems], [products], and [sales].
  /// Optionally filtered by [startDate] and [endDate].
  ///
  /// Returns a list of [CategorySalesShare] sorted descending by revenue.
  /// If total sales are zero or items are empty, returns an empty list.
  static List<CategorySalesShare> computeCategoryShares({
    required List<SaleItem> saleItems,
    required List<Product> products,
    required List<Sale> sales,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    if (saleItems.isEmpty || products.isEmpty || sales.isEmpty) {
      return const [];
    }

    // 1. Build productId -> category lookup
    final productCategoryMap = {
      for (final p in products) p.id: p.category,
    };

    // 2. Identify sales within the date window
    final validSaleIds = <int>{};
    for (final sale in sales) {
      final date = sale.createdAt;
      if (startDate != null && date.isBefore(startDate)) continue;
      if (endDate != null && date.isAfter(endDate)) continue;
      validSaleIds.add(sale.id);
    }

    if (validSaleIds.isEmpty) {
      return const [];
    }

    // 3. Aggregate revenue and quantity per category
    final categoryRevenueMap = <String, double>{};
    final categoryQtyMap = <String, double>{};
    double grandTotalRevenue = 0.0;

    for (final item in saleItems) {
      if (!validSaleIds.contains(item.saleId)) continue;

      final category = productCategoryMap[item.productId] ?? 'Other';
      final revenue = item.quantity * item.unitPrice;

      categoryRevenueMap[category] =
          (categoryRevenueMap[category] ?? 0.0) + revenue;
      categoryQtyMap[category] =
          (categoryQtyMap[category] ?? 0.0) + item.quantity;
      grandTotalRevenue += revenue;
    }

    if (grandTotalRevenue <= 0.0) {
      return const [];
    }

    // 4. Transform into CategorySalesShare sorted descending by revenue
    final shares = categoryRevenueMap.entries.map((entry) {
      final category = entry.key;
      final revenue = entry.value;
      final percentage = (revenue / grandTotalRevenue) * 100.0;
      final quantity = categoryQtyMap[category] ?? 0.0;

      return CategorySalesShare(
        category: category,
        totalRevenue: revenue,
        percentage: percentage,
        totalQuantity: quantity,
      );
    }).toList()
      ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));

    return shares;
  }
}
