import 'package:sqflite/sqflite.dart';

import '../../models/budget.dart';
import '../db/app_database.dart';

class BudgetRepository {
  BudgetRepository(this._db);
  final AppDatabase _db;

  Future<List<Budget>> all() async {
    final rows = await _db.db.query('budgets');
    return rows.map(Budget.fromMap).toList();
  }

  Future<void> upsert(Budget b) async {
    await _db.db.insert(
      'budgets',
      b.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }
}
