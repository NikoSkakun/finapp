import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category.dart';
import '../state/providers.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/icons.dart';
import '../widgets/month_switcher.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final byCat = ref.watch(monthExpenseByCategoryProvider);
    final cats = ref.watch(allCategoriesProvider);
    final totals = ref.watch(monthTotalsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          const MonthSwitcher(),
          const SizedBox(height: 16),
          totals.when(
            loading: () => const SizedBox(height: 200),
            error: (e, _) => Text('Error: $e'),
            data: (t) {
              return byCat.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (e, _) => Text('Error: $e'),
                data: (spendMap) {
                  final catList = cats.valueOrNull ?? const <Category>[];
                  final catById = {for (final c in catList) c.id: c};
                  final entries = spendMap.entries.toList()
                    ..sort((a, b) => b.value.compareTo(a.value));
                  final total = entries.fold<double>(0, (s, e) => s + e.value);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Spent this month',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      )),
                              const SizedBox(height: 4),
                              Text(
                                formatMoney(t.expense),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.expenseCoral,
                                    ),
                              ),
                              const SizedBox(height: 16),
                              if (entries.isEmpty)
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 40),
                                    child: Text(
                                      'No expenses yet for this month.',
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                SizedBox(
                                  height: 220,
                                  child: PieChart(
                                    PieChartData(
                                      sectionsSpace: 3,
                                      centerSpaceRadius: 56,
                                      sections: [
                                        for (final e in entries)
                                          PieChartSectionData(
                                            value: e.value,
                                            color: catById[e.key] != null
                                                ? Color(catById[e.key]!.color)
                                                : Theme.of(context)
                                                    .colorScheme
                                                    .outline,
                                            radius: 48,
                                            showTitle: false,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (entries.isNotEmpty) ...[
                        Text(
                          'Breakdown',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Card(
                          child: Column(
                            children: [
                              for (var i = 0; i < entries.length; i++) ...[
                                _CategoryRow(
                                  category: catById[entries[i].key],
                                  amount: entries[i].value,
                                  share: total == 0
                                      ? 0
                                      : entries[i].value / total,
                                ),
                                if (i < entries.length - 1)
                                  const Divider(indent: 16, endIndent: 16),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.amount,
    required this.share,
  });
  final Category? category;
  final double amount;
  final double share;

  @override
  Widget build(BuildContext context) {
    final color = category != null
        ? Color(category!.color)
        : Theme.of(context).colorScheme.outline;
    final name = category?.name ?? 'Uncategorized';
    final icon = category != null ? iconFor(category!.icon) : Icons.help_outline;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: share.clamp(0, 1),
                    minHeight: 6,
                    backgroundColor: color.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatMoney(amount),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${(share * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
            ],
          ),
        ],
      ),
    );
  }
}
