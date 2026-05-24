import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/transaction.dart';
import '../state/providers.dart';
import '../utils/formatters.dart';
import '../widgets/month_switcher.dart';
import '../widgets/transaction_tile.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txsAsync = ref.watch(recentTransactionsProvider);
    final totalsAsync = ref.watch(monthTotalsProvider);
    final month = ref.watch(selectedMonthProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: RefreshIndicator(
        onRefresh: () async => bumpData(ref),
        child: txsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (txs) {
            final start = DateTime(month.year, month.month);
            final end = DateTime(month.year, month.month + 1);
            final inMonth = txs
                .where((t) => !t.date.isBefore(start) && t.date.isBefore(end))
                .toList();
            final grouped = groupBy<Tx, DateTime>(
              inMonth,
              (t) => DateTime(t.date.year, t.date.month, t.date.day),
            );
            final days = grouped.keys.toList()
              ..sort((a, b) => b.compareTo(a));

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                const MonthSwitcher(),
                const SizedBox(height: 12),
                totalsAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (e, _) => Text('Error: $e'),
                  data: (t) => _TotalsBar(income: t.income, expense: t.expense),
                ),
                const SizedBox(height: 16),
                if (inMonth.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: Text(
                        'No transactions for this month.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                for (final day in days) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          formatDayHeader(day),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          _daySummary(grouped[day]!),
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < grouped[day]!.length; i++) ...[
                          TransactionTile(tx: grouped[day]![i]),
                          if (i < grouped[day]!.length - 1)
                            const Divider(indent: 64),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  String _daySummary(List<Tx> txs) {
    double income = 0, expense = 0;
    for (final t in txs) {
      if (t.type == TxType.income) income += t.amount;
      if (t.type == TxType.expense) expense += t.amount;
    }
    final parts = <String>[];
    if (income > 0) parts.add('+${formatMoney(income)}');
    if (expense > 0) parts.add('−${formatMoney(expense)}');
    return parts.join('  ');
  }
}

class _TotalsBar extends StatelessWidget {
  const _TotalsBar({required this.income, required this.expense});
  final double income;
  final double expense;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _Cell(label: 'Income', value: formatMoney(income), color: cs.primary),
            Container(width: 1, height: 32, color: cs.outlineVariant),
            _Cell(
              label: 'Expense',
              value: formatMoney(expense),
              color: cs.error,
            ),
            Container(width: 1, height: 32, color: cs.outlineVariant),
            _Cell(
              label: 'Net',
              value: formatMoney(income - expense, sign: true),
              color: cs.onSurface,
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
}
