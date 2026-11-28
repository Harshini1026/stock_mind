import 'package:drift/drift.dart';
import '../database/app_database.dart';

class ExpenseRepository {
  final AppDatabase _db;

  ExpenseRepository(this._db);

  Future<List<Expense>> getAllExpenses() => _db.select(_db.expenses).get();

  Stream<List<Expense>> watchAllExpenses() => _db.select(_db.expenses).watch();

  Future<int> insertExpense(ExpensesCompanion expense) {
    return _db.into(_db.expenses).insert(expense);
  }

  Future<int> deleteExpense(int id) {
    return (_db.delete(_db.expenses)..where((tbl) => tbl.id.equals(id))).go();
  }

  Future<int> getExpensesCount() async {
    final countExp = _db.expenses.id.count();
    final query = _db.selectOnly(_db.expenses)..addColumns([countExp]);
    final result = await query.map((row) => row.read(countExp)).getSingle();
    return result ?? 0;
  }

  Stream<int> watchExpensesCount() {
    final countExp = _db.expenses.id.count();
    final query = _db.selectOnly(_db.expenses)..addColumns([countExp]);
    return query.map((row) => row.read(countExp) ?? 0).watchSingle();
  }

  Future<double> getTotalExpenses() async {
    final sumExp = _db.expenses.amount.sum();
    final query = _db.selectOnly(_db.expenses)..addColumns([sumExp]);
    final result = await query.map((row) => row.read(sumExp)).getSingle();
    return result ?? 0.0;
  }
}
