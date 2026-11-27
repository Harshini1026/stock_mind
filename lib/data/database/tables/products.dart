import 'package:drift/drift.dart';

/// Products table for grocery inventory.
/// Includes aliases for Tamil/Tanglish fuzzy voice matching.
class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get aliases => text()(); // Comma-separated Tamil/Tanglish names e.g. "sugar,sakkarai,seeni"
  TextColumn get unit => text()(); // packet, kg, litre, piece
  RealColumn get sellingPrice => real()();
  RealColumn get costPrice => real()();
  RealColumn get stock => real()();
  RealColumn get safetyStock => real()();
  IntColumn get supplierDeliveryDays => integer()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  TextColumn get category => text()();
}
