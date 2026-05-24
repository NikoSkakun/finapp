import 'package:sqflite/sqflite.dart';

import '../../models/account.dart';
import '../db/app_database.dart';

class AccountRepository {
  AccountRepository(this._db);
  final AppDatabase _db;

  Future<List<Account>> all({bool includeArchived = false}) async {
    final rows = await _db.db.query(
      'accounts',
      where: includeArchived ? null : 'archived = 0',
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(Account.fromMap).toList();
  }

  Future<void> upsert(Account a) async {
    await _db.db.insert(
      'accounts',
      a.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  /// Current balance = opening + sum(income) − sum(expense) +
  /// transfers in − transfers out.
  Future<Map<String, double>> balances() async {
    final rows = await _db.db.rawQuery('''
      SELECT a.id AS id,
        a.opening_balance
          + COALESCE((SELECT SUM(amount) FROM transactions_t
              WHERE account_id = a.id AND type = 'income'), 0)
          - COALESCE((SELECT SUM(amount) FROM transactions_t
              WHERE account_id = a.id AND type = 'expense'), 0)
          - COALESCE((SELECT SUM(amount) FROM transactions_t
              WHERE account_id = a.id AND type = 'transfer'), 0)
          + COALESCE((SELECT SUM(amount) FROM transactions_t
              WHERE to_account_id = a.id AND type = 'transfer'), 0)
          AS balance
      FROM accounts a
    ''');
    return {
      for (final r in rows)
        r['id']! as String: (r['balance']! as num).toDouble(),
    };
  }
}
