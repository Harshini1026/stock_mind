import 'package:drift/drift.dart';
import 'products.dart';
import 'purchase_drafts.dart';

/// Items within a draft purchase order.
class PurchaseDraftItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get draftId => integer().references(PurchaseDrafts, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  RealColumn get quantity => real()();
  RealColumn get unitCost => real()();
}
