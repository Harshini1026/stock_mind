import 'package:drift/drift.dart';

/// Sales table recording customer transactions.
class Sales extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get createdAt => dateTime()();
  RealColumn get totalAmount => real()();
  TextColumn get source => text()(); // 'voice', 'manual'
  TextColumn get paymentMode => text().withDefault(const Constant('Cash'))(); // 'Cash', 'UPI'
}
