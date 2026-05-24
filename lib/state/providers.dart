import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/budget_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../models/account.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/transaction.dart';

final accountRepoProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(databaseProvider)),
);
final categoryRepoProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(ref.watch(databaseProvider)),
);
final txRepoProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(ref.watch(databaseProvider)),
);
final budgetRepoProvider = Provider<BudgetRepository>(
  (ref) => BudgetRepository(ref.watch(databaseProvider)),
);

/// Bumped after any mutation so dependent FutureProviders refetch.
final dataRevisionProvider = StateProvider<int>((ref) => 0);

void bumpData(WidgetRef ref) =>
    ref.read(dataRevisionProvider.notifier).update((v) => v + 1);

void bumpDataR(Ref ref) =>
    ref.read(dataRevisionProvider.notifier).update((v) => v + 1);

final accountsProvider = FutureProvider<List<Account>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(accountRepoProvider).all();
});

final balancesProvider = FutureProvider<Map<String, double>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(accountRepoProvider).balances();
});

final expenseCategoriesProvider = FutureProvider<List<Category>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(categoryRepoProvider).all(kind: CategoryKind.expense);
});

final incomeCategoriesProvider = FutureProvider<List<Category>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(categoryRepoProvider).all(kind: CategoryKind.income);
});

final allCategoriesProvider = FutureProvider<List<Category>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(categoryRepoProvider).all();
});

final recentTransactionsProvider = FutureProvider<List<Tx>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(txRepoProvider).recent(limit: 100);
});

final selectedMonthProvider = StateProvider<DateTime>(
  (ref) {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  },
);

DateTime _monthStart(DateTime d) => DateTime(d.year, d.month);
DateTime _monthEnd(DateTime d) => DateTime(d.year, d.month + 1);

final monthTotalsProvider =
    FutureProvider<({double income, double expense})>((ref) async {
  ref.watch(dataRevisionProvider);
  final m = ref.watch(selectedMonthProvider);
  return ref.watch(txRepoProvider).totals(_monthStart(m), _monthEnd(m));
});

final monthExpenseByCategoryProvider =
    FutureProvider<Map<String, double>>((ref) async {
  ref.watch(dataRevisionProvider);
  final m = ref.watch(selectedMonthProvider);
  return ref
      .watch(txRepoProvider)
      .expenseByCategory(_monthStart(m), _monthEnd(m));
});

final budgetsProvider = FutureProvider<List<Budget>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.watch(budgetRepoProvider).all();
});
