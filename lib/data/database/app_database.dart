import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/products.dart';
import 'tables/sales.dart';
import 'tables/sale_items.dart';
import 'tables/stock_movements.dart';
import 'tables/expenses.dart';
import 'tables/purchase_drafts.dart';
import 'tables/purchase_draft_items.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Products,
  Sales,
  SaleItems,
  StockMovements,
  Expenses,
  PurchaseDrafts,
  PurchaseDraftItems,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(sales, sales.paymentMode);
          }
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'stockmind_db');
  }
}
