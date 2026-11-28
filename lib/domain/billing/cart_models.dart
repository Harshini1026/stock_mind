import '../../data/database/app_database.dart';

class CartItem {
  final Product product;
  final double quantity;
  final double unitPrice;
  final double unitCost;

  const CartItem({
    required this.product,
    required this.quantity,
    required this.unitPrice,
    required this.unitCost,
  });

  double get lineTotal => quantity * unitPrice;
  double get lineCost => quantity * unitCost;
  double get estimatedProfit => lineTotal - lineCost;

  CartItem copyWith({
    Product? product,
    double? quantity,
    double? unitPrice,
    double? unitCost,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      unitCost: unitCost ?? this.unitCost,
    );
  }

  @override
  String toString() =>
      'CartItem(${product.name}, qty: $quantity, price: ₹$unitPrice)';
}

class BillCheckoutResult {
  final int saleId;
  final List<CartItem> items;
  final double totalAmount;
  final double estimatedProfit;
  final String paymentMode;
  final Map<int, double> newStockMap;

  const BillCheckoutResult({
    required this.saleId,
    required this.items,
    required this.totalAmount,
    required this.estimatedProfit,
    required this.paymentMode,
    required this.newStockMap,
  });
}
