import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/domain/billing/cart_service.dart';

void main() {
  group('CartService Unit Tests', () {
    late Product sampleProduct1;
    late Product sampleProduct2;
    late CartService cartService;

    setUp(() {
      sampleProduct1 = const Product(
        id: 1,
        name: 'White Refined Sugar',
        aliases: 'sugar,sakkarai,cheeni',
        unit: 'kg',
        costPrice: 38.0,
        sellingPrice: 45.0,
        stock: 10.0,
        safetyStock: 5.0,
        expiryDate: null,
        category: 'Groceries',
        supplierDeliveryDays: 2,
      );

      sampleProduct2 = const Product(
        id: 2,
        name: 'Gold Winner Sunflower Oil',
        aliases: 'oil,ennai,sunflower oil',
        unit: 'litre',
        costPrice: 110.0,
        sellingPrice: 130.0,
        stock: 5.0,
        safetyStock: 3.0,
        expiryDate: null,
        category: 'Groceries',
        supplierDeliveryDays: 1,
      );

      cartService = CartService();
    });

    test('starts empty with zero totals', () {
      expect(cartService.isEmpty, isTrue);
      expect(cartService.itemCount, 0);
      expect(cartService.totalUnits, 0.0);
      expect(cartService.totalAmount, 0.0);
      expect(cartService.estimatedProfit, 0.0);
    });

    test('adds items and calculates lineTotal and estimatedProfit correctly', () {
      cartService.addItem(sampleProduct1, quantity: 2.0);
      expect(cartService.itemCount, 1);
      expect(cartService.totalUnits, 2.0);
      expect(cartService.totalAmount, 90.0); // 2 * 45
      expect(cartService.estimatedProfit, 14.0); // 2 * (45 - 38)

      cartService.addItem(sampleProduct2, quantity: 1.0);
      expect(cartService.itemCount, 2);
      expect(cartService.totalUnits, 3.0);
      expect(cartService.totalAmount, 220.0); // 90 + 130
      expect(cartService.estimatedProfit, 34.0); // 14 + 20
    });

    test('enforces stock limit and throws friendly Tanglish StateError', () {
      expect(
        () => cartService.addItem(sampleProduct1, quantity: 15.0),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('White Refined Sugar-la 10 dhaan irukku'),
        )),
      );

      // Should succeed up to exact stock
      cartService.addItem(sampleProduct1, quantity: 10.0);
      expect(cartService.totalUnits, 10.0);

      // Adding 1 more exceeds stock
      expect(
        () => cartService.addItem(sampleProduct1, quantity: 1.0),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('White Refined Sugar-la 10 dhaan irukku'),
        )),
      );
    });

    test('increase and decrease quantities properly', () {
      cartService.addItem(sampleProduct1, quantity: 2.0);
      cartService.increaseQuantity(sampleProduct1, step: 3.0);
      expect(cartService.getItem(1)!.quantity, 5.0);

      cartService.decreaseQuantity(sampleProduct1, step: 2.0);
      expect(cartService.getItem(1)!.quantity, 3.0);

      // Decreasing beyond quantity removes item from cart
      cartService.decreaseQuantity(sampleProduct1, step: 5.0);
      expect(cartService.getItem(1), isNull);
      expect(cartService.isEmpty, isTrue);
    });

    test('setQuantity updates or removes item, respecting stock', () {
      cartService.setQuantity(sampleProduct1, 4.0);
      expect(cartService.getItem(1)!.quantity, 4.0);

      cartService.setQuantity(sampleProduct1, 0.0);
      expect(cartService.getItem(1), isNull);

      expect(
        () => cartService.setQuantity(sampleProduct2, 10.0),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Gold Winner Sunflower Oil-la 5 dhaan irukku'),
        )),
      );
    });

    test('removeItem and clear work as expected', () {
      cartService.addItem(sampleProduct1, quantity: 1.0);
      cartService.addItem(sampleProduct2, quantity: 2.0);
      expect(cartService.itemCount, 2);

      cartService.removeItem(sampleProduct1.id);
      expect(cartService.itemCount, 1);
      expect(cartService.getItem(sampleProduct1.id), isNull);

      cartService.clear();
      expect(cartService.isEmpty, isTrue);
      expect(cartService.totalAmount, 0.0);
    });
  });
}
