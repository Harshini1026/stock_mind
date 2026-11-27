import 'package:drift/drift.dart';

/// Expenses tracking shop operational costs.
class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  TextColumn get category => text()(); // rent share, electricity, transport, wages, etc.
  RealColumn get amount => real()();
  TextColumn get note => text().nullable()();
}
