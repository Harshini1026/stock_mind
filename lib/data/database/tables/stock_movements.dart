import 'package:drift/drift.dart';
import 'products.dart';

/// Stock movements ledger tracking every inventory change.
class StockMovements extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get type => text()(); // 'sale', 'purchase', 'manual'
  RealColumn get quantityChange => real()();
  RealColumn get stockAfter => real()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}
