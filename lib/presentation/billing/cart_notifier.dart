import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../domain/billing/cart_models.dart';
import '../../domain/billing/cart_service.dart';
import '../../domain/services/metrics_service.dart';

class CartState {
  final Map<int, CartItem> items;
  final String paymentMode; // 'Cash' or 'UPI'
  final bool isCheckingOut;
  final String? errorMessage;

  const CartState({
    this.items = const {},
    this.paymentMode = 'Cash',
    this.isCheckingOut = false,
    this.errorMessage,
  });

  List<CartItem> get itemList => items.values.toList();
  int get itemCount => items.length;
  bool get isEmpty => items.isEmpty;

  double get totalUnits =>
      items.values.fold(0.0, (sum, item) => sum + item.quantity);
  double get totalAmount =>
      items.values.fold(0.0, (sum, item) => sum + item.lineTotal);
  double get estimatedProfit =>
      items.values.fold(0.0, (sum, item) => sum + item.estimatedProfit);

  CartState copyWith({
    Map<int, CartItem>? items,
    String? paymentMode,
    bool? isCheckingOut,
    String? Function()? errorMessage,
  }) {
    return CartState(
      items: items ?? this.items,
      paymentMode: paymentMode ?? this.paymentMode,
      isCheckingOut: isCheckingOut ?? this.isCheckingOut,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
    );
  }
}

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() {
    return const CartState();
  }

  void setPaymentMode(String mode) {
    state = state.copyWith(paymentMode: mode, errorMessage: () => null);
  }

  void addItem(Product product, {double quantity = 1.0}) {
    try {
      final service = CartService(Map.of(state.items));
      service.addItem(product, quantity: quantity);
      state = state.copyWith(
        items: service.itemMap,
        errorMessage: () => null,
      );
    } catch (e) {
      state = state.copyWith(
        errorMessage: () => e.toString().replaceFirst('Bad state: ', ''),
      );
      rethrow;
    }
  }

  void increase(Product product, {double step = 1.0}) {
    addItem(product, quantity: step);
  }

  void decrease(Product product, {double step = 1.0}) {
    final service = CartService(Map.of(state.items));
    service.decreaseQuantity(product, step: step);
    state = state.copyWith(
      items: service.itemMap,
      errorMessage: () => null,
    );
  }

  void setQuantity(Product product, double newQuantity) {
    try {
      final service = CartService(Map.of(state.items));
      service.setQuantity(product, newQuantity);
      state = state.copyWith(
        items: service.itemMap,
        errorMessage: () => null,
      );
    } catch (e) {
      state = state.copyWith(
        errorMessage: () => e.toString().replaceFirst('Bad state: ', ''),
      );
      rethrow;
    }
  }

  void remove(int productId) {
    final service = CartService(Map.of(state.items));
    service.removeItem(productId);
    state = state.copyWith(
      items: service.itemMap,
      errorMessage: () => null,
    );
  }

  void clear() {
    state = state.copyWith(
      items: const {},
      errorMessage: () => null,
    );
  }

  Future<BillCheckoutResult> checkout({String source = 'manual'}) async {
    if (state.isEmpty) {
      throw StateError('Cannot checkout an empty bill');
    }

    state = state.copyWith(isCheckingOut: true, errorMessage: () => null);

    try {
      final salesRepo = ref.read(salesRepositoryProvider);
      final result = await salesRepo.recordBillSaleAtomic(
        items: state.itemList,
        totalAmount: state.totalAmount,
        paymentMode: state.paymentMode,
        source: source,
      );

      // Invalidate relevant providers across Home, Inventory, Insights
      ref.invalidate(allProductsStreamProvider);
      ref.invalidate(allSalesStreamProvider);
      ref.invalidate(dashboardMetricsProvider);

      clear();
      state = state.copyWith(isCheckingOut: false);
      return result;
    } catch (e) {
      state = state.copyWith(
        isCheckingOut: false,
        errorMessage: () => e.toString().replaceFirst('Bad state: ', ''),
      );
      rethrow;
    }
  }
}

final cartNotifierProvider =
    NotifierProvider<CartNotifier, CartState>(CartNotifier.new);
