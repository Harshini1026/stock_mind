import 'package:drift/drift.dart';

/// Draft purchase orders for restocking.
class PurchaseDrafts extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get status => text()(); // 'draft', 'approved', 'discarded'
}
