import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/app_database.dart';
import 'expense_repository.dart';
import 'product_repository.dart';
import 'purchase_draft_repository.dart';
import 'sales_repository.dart';
import 'stock_movement_repository.dart';

/// Database singleton provider
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

/// Product repository provider
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(ref.watch(appDatabaseProvider));
});

/// Sales repository provider
final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(ref.watch(appDatabaseProvider));
});

/// Stock movement repository provider
final stockMovementRepositoryProvider = Provider<StockMovementRepository>((ref) {
  return StockMovementRepository(ref.watch(appDatabaseProvider));
});

/// Expense repository provider
final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepository(ref.watch(appDatabaseProvider));
});

/// Purchase draft repository provider
final purchaseDraftRepositoryProvider = Provider<PurchaseDraftRepository>((ref) {
  return PurchaseDraftRepository(ref.watch(appDatabaseProvider));
});

/// Reactive stream provider for total product count
final productCountProvider = StreamProvider<int>((ref) {
  return ref.watch(productRepositoryProvider).watchProductCount();
});

/// Reactive stream provider for total sales transactions count
final salesCountProvider = StreamProvider<int>((ref) {
  return ref.watch(salesRepositoryProvider).watchSalesCount();
});

/// Reactive stream provider for low stock products (stock <= safetyStock)
final lowStockProductsProvider = StreamProvider<List<Product>>((ref) {
  return ref.watch(productRepositoryProvider).watchLowStockProducts();
});

/// Reactive stream provider for today's sales revenue
final todaySalesTotalProvider = StreamProvider<double>((ref) {
  return ref.watch(salesRepositoryProvider).watchTodaySalesTotal();
});
