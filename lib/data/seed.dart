import 'package:uuid/uuid.dart';

import '../models/account.dart';
import '../models/category.dart';
import 'db/app_database.dart';

const _uuid = Uuid();

/// Seed sensible defaults the first time the app launches so users see
/// something useful rather than a blank slate.
Future<void> seedIfEmpty(AppDatabase db) async {
  final accountCount = (await db.db.rawQuery(
    'SELECT COUNT(*) AS c FROM accounts',
  )).first['c'] as int;
  if (accountCount > 0) return;

  final accounts = <Account>[
    Account(
      id: _uuid.v4(),
      name: 'Wallet',
      type: AccountType.cash,
      currency: 'USD',
      openingBalance: 120,
      color: 0xFF34C28A,
      icon: 'wallet',
      sortOrder: 0,
    ),
    Account(
      id: _uuid.v4(),
      name: 'Checking',
      type: AccountType.bank,
      currency: 'USD',
      openingBalance: 2400,
      color: 0xFF0E8388,
      icon: 'bank',
      sortOrder: 1,
    ),
    Account(
      id: _uuid.v4(),
      name: 'Credit Card',
      type: AccountType.card,
      currency: 'USD',
      openingBalance: 0,
      color: 0xFFEF5C5C,
      icon: 'card',
      sortOrder: 2,
    ),
    Account(
      id: _uuid.v4(),
      name: 'Savings',
      type: AccountType.savings,
      currency: 'USD',
      openingBalance: 5600,
      color: 0xFFF2A93B,
      icon: 'piggy',
      sortOrder: 3,
    ),
  ];

  final expenseCats = <(String, String, int)>[
    ('Food', 'restaurant', 0xFFEF5C5C),
    ('Groceries', 'cart', 0xFF34C28A),
    ('Transport', 'car', 0xFF6C7BFF),
    ('Bills', 'receipt', 0xFFF2A93B),
    ('Shopping', 'bag', 0xFFC56AE0),
    ('Health', 'heart', 0xFFFF7FA8),
    ('Fun', 'sparkles', 0xFF0E8388),
    ('Home', 'home', 0xFF8B9A7B),
  ];
  final incomeCats = <(String, String, int)>[
    ('Salary', 'work', 0xFF34C28A),
    ('Side', 'briefcase', 0xFF0E8388),
    ('Gift', 'gift', 0xFFF2A93B),
  ];

  final batch = db.db.batch();
  var order = 0;
  for (final a in accounts) {
    batch.insert('accounts', a.toMap());
  }
  for (final (name, icon, color) in expenseCats) {
    batch.insert(
      'categories',
      Category(
        id: _uuid.v4(),
        name: name,
        kind: CategoryKind.expense,
        color: color,
        icon: icon,
        sortOrder: order++,
      ).toMap(),
    );
  }
  order = 0;
  for (final (name, icon, color) in incomeCats) {
    batch.insert(
      'categories',
      Category(
        id: _uuid.v4(),
        name: name,
        kind: CategoryKind.income,
        color: color,
        icon: icon,
        sortOrder: order++,
      ).toMap(),
    );
  }
  await batch.commit(noResult: true);
}
