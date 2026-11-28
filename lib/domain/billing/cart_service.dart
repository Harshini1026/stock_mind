import '../../data/database/app_database.dart';
import 'cart_models.dart';

/// Pure Dart cart service managing bill items, stock constraints, and totals.
class CartService {
  final Map<int, CartItem> _items = {};

  CartService([Map<int, CartItem>? initial]) {
    if (initial != null) {
      _items.addAll(initial);
    }
  }

  List<CartItem> get items => _items.values.toList();
  Map<int, CartItem> get itemMap => Map.unmodifiable(_items);
  int get itemCount => _items.length;
  bool get isEmpty => _items.isEmpty;

  double get totalUnits =>
      _items.values.fold(0.0, (sum, item) => sum + item.quantity);
  double get totalAmount =>
      _items.values.fold(0.0, (sum, item) => sum + item.lineTotal);
  double get estimatedProfit =>
      _items.values.fold(0.0, (sum, item) => sum + item.estimatedProfit);

  CartItem? getItem(int productId) => _items[productId];

  /// Adds a product to the cart with the requested quantity.
  /// Throws StateError with friendly Tanglish message if exceeds available stock.
  void addItem(Product product, {double quantity = 1.0}) {
    if (quantity <= 0) return;
    final currentQty = _items[product.id]?.quantity ?? 0.0;
    final targetQty = currentQty + quantity;

    if (targetQty > product.stock) {
      throw StateError('${product.name}-la ${product.stock.toInt()} dhaan irukku');
    }

    _items[product.id] = CartItem(
      product: product,
      quantity: targetQty,
      unitPrice: product.sellingPrice,
      unitCost: product.costPrice,
    );
  }

  /// Sets absolute quantity for an item. If quantity <= 0, removes the item.
  /// Throws StateError if exceeds available stock.
  void setQuantity(Product product, double newQuantity) {
    if (newQuantity <= 0) {
      _items.remove(product.id);
      return;
    }

    if (newQuantity > product.stock) {
      throw StateError('${product.name}-la ${product.stock.toInt()} dhaan irukku');
    }

    _items[product.id] = CartItem(
      product: product,
      quantity: newQuantity,
      unitPrice: product.sellingPrice,
      unitCost: product.costPrice,
    );
  }

  /// Increases quantity by step (default 1.0). Throws if exceeds stock.
  void increaseQuantity(Product product, {double step = 1.0}) {
    addItem(product, quantity: step);
  }

  /// Decreases quantity by step (default 1.0). If reaches 0, removes item.
  void decreaseQuantity(Product product, {double step = 1.0}) {
    final existing = _items[product.id];
    if (existing == null) return;

    final targetQty = existing.quantity - step;
    if (targetQty <= 0) {
      _items.remove(product.id);
    } else {
      _items[product.id] = existing.copyWith(quantity: targetQty);
    }
  }

  /// Removes an item from the cart.
  void removeItem(int productId) {
    _items.remove(productId);
  }

  /// Empties the cart.
  void clear() {
    _items.clear();
  }
}
