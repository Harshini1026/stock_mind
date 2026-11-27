import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/domain/models/suggestion_models.dart';
import 'package:stock_mind/domain/services/suggestions_service.dart';

void main() {
  const service = SuggestionsService();
  final now = DateTime(2026, 11, 27, 12, 0, 0);

  test('generateSuggestions combines and ranks suggestions by priority', () {
    // 1. Urgent low stock product
    final urgentProduct = Product(
      id: 1,
      name: 'Surf Excel Detergent',
      aliases: 'surf',
      unit: 'packet',
      sellingPrice: 120.0,
      costPrice: 95.0,
      stock: 2.0,
      safetyStock: 10.0, // stock <= safety stock
      supplierDeliveryDays: 2,
      category: 'Household',
    );

    // 2. Slow mover with safe margin
    final slowMover = Product(
      id: 2,
      name: 'Herbal Shampoo',
      aliases: 'shampoo',
      unit: 'bottle',
      sellingPrice: 200.0,
      costPrice: 150.0,
      stock: 40.0,
      safetyStock: 5.0,
      supplierDeliveryDays: 2,
      category: 'Personal Care',
    );

    // 3. Growth product (oil)
    final growthProduct = Product(
      id: 3,
      name: 'Gold Winner Oil',
      aliases: 'oil',
      unit: 'litre',
      sellingPrice: 150.0,
      costPrice: 120.0,
      stock: 100.0,
      safetyStock: 20.0,
      supplierDeliveryDays: 2,
      category: 'Oils',
    );

    // 4. Product expiring in 2 days
    final expiringSoonProduct = Product(
      id: 4,
      name: 'Aavin Milk Packet',
      aliases: 'milk',
      unit: 'packet',
      sellingPrice: 26.0,
      costPrice: 22.0,
      stock: 30.0,
      safetyStock: 10.0,
      supplierDeliveryDays: 1,
      expiryDate: now.add(const Duration(days: 2)),
      category: 'Dairy',
    );

    // Sales data:
    // Urgent: 3/day
    // Slow mover: 1 unit total
    // Oil: 10 units prev week, 30 units this week (+200% trend)
    final sales = [
      Sale(id: 1, createdAt: now.subtract(const Duration(days: 10)), totalAmount: 1500.0, source: 'manual'),
      Sale(id: 2, createdAt: now.subtract(const Duration(days: 1)), totalAmount: 5000.0, source: 'manual'),
    ];
    final items = [
      SaleItem(id: 1, saleId: 2, productId: 1, quantity: 21.0, unitPrice: 120.0, unitCost: 95.0),
      SaleItem(id: 2, saleId: 2, productId: 2, quantity: 1.0, unitPrice: 200.0, unitCost: 150.0),
      SaleItem(id: 3, saleId: 1, productId: 3, quantity: 10.0, unitPrice: 150.0, unitCost: 120.0),
      SaleItem(id: 4, saleId: 2, productId: 3, quantity: 30.0, unitPrice: 150.0, unitCost: 120.0),
    ];

    final suggestions = service.generateSuggestions(
      [urgentProduct, slowMover, growthProduct, expiringSoonProduct],
      items,
      sales,
      now,
    );

    expect(suggestions, isNotEmpty);

    // Verify all priorities are in descending order: high before medium before low
    for (int i = 0; i < suggestions.length - 1; i++) {
      expect(
        suggestions[i].priority.index,
        lessThanOrEqualTo(suggestions[i + 1].priority.index),
      );
    }

    // High priority suggestions must include urgent reorder and expiring in 2 days
    final highPriority = suggestions.where((s) => s.priority == SuggestionPriority.high).toList();
    expect(highPriority.any((s) => s.type == SuggestionType.reorder), isTrue);
    expect(highPriority.any((s) => s.type == SuggestionType.expiringSoon), isTrue);

    // Medium priority suggestions must include growth product and 5% clearance discount
    final medPriority = suggestions.where((s) => s.priority == SuggestionPriority.medium).toList();
    expect(medPriority.any((s) => s.type == SuggestionType.growthProduct), isTrue);
    expect(medPriority.any((s) => s.type == SuggestionType.slowMoverDiscount), isTrue);
  });
}
