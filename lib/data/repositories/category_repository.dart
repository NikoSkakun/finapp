import 'package:sqflite/sqflite.dart';

import '../../models/category.dart';
import '../db/app_database.dart';

class CategoryRepository {
  CategoryRepository(this._db);
  final AppDatabase _db;

  Future<List<Category>> all({
    CategoryKind? kind,
    bool includeArchived = false,
  }) async {
    final clauses = <String>[];
    final args = <Object?>[];
    if (!includeArchived) clauses.add('archived = 0');
    if (kind != null) {
      clauses.add('kind = ?');
      args.add(kind.name);
    }
    final rows = await _db.db.query(
      'categories',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(Category.fromMap).toList();
  }

  Future<void> upsert(Category c) async {
    await _db.db.insert(
      'categories',
      c.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    await _db.db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
