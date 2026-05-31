import 'package:sqflite/sqflite.dart';

import '../../models/transaction.dart';
import '../db/app_database.dart';

class TransactionRepository {
  TransactionRepository(this._db);
  final AppDatabase _db;

  Future<List<Tx>> recent({int limit = 50}) async {
    final rows = await _db.db.query(
      'transactions_t',
      orderBy: 'date DESC, created_at DESC',
      limit: limit,
    );
    return rows.map(Tx.fromMap).toList();
  }

  Future<List<Tx>> inRange(DateTime from, DateTime to) async {
    final rows = await _db.db.query(
      'transactions_t',
      where: 'date >= ? AND date < ?',
      whereArgs: [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
      orderBy: 'date DESC, created_at DESC',
    );
    return rows.map(Tx.fromMap).toList();
  }

  Future<void> upsert(Tx t) async {
    await _db.db.insert(
      'transactions_t',
      t.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.db.delete('transactions_t', where: 'id = ?', whereArgs: [id]);
  }

  /// Total spent per category in [from, to). Only expense transactions.
  Future<Map<String, double>> expenseByCategory(
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _db.db.rawQuery('''
      SELECT category_id AS cat, SUM(amount) AS total
      FROM transactions_t
      WHERE type = 'expense' AND date >= ? AND date < ?
      GROUP BY category_id
    ''', [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch]);
    return {
      for (final r in rows)
        (r['cat'] as String? ?? '_uncategorized'):
            (r['total']! as num).toDouble(),
    };
  }

  Future<({double income, double expense})> totals(
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _db.db.rawQuery('''
      SELECT type, SUM(amount) AS total
      FROM transactions_t
      WHERE (type = 'income' OR type = 'expense')
        AND date >= ? AND date < ?
      GROUP BY type
    ''', [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch]);
    double income = 0, expense = 0;
    for (final r in rows) {
      final t = r['type'] as String;
      final v = (r['total']! as num).toDouble();
      if (t == 'income') income = v;
      if (t == 'expense') expense = v;
    }
    return (income: income, expense: expense);
  }
}
