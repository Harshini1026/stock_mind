import 'package:drift/drift.dart';
import 'products.dart';
import 'sales.dart';

/// Line items associated with each sale transaction.
class SaleItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(Sales, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  RealColumn get quantity => real()();
  RealColumn get unitPrice => real()();
  RealColumn get unitCost => real()();
}
