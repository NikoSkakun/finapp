import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/budget.dart';
import '../models/category.dart';
import '../state/providers.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/icons.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgetsAsync = ref.watch(budgetsProvider);
    final catsAsync = ref.watch(expenseCategoriesProvider);
    final spendAsync = ref.watch(monthExpenseByCategoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _edit(context, ref, null),
          ),
        ],
      ),
      body: budgetsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (budgets) {
          final cats = catsAsync.valueOrNull ?? const <Category>[];
          final catById = {for (final c in cats) c.id: c};
          final spend = spendAsync.valueOrNull ?? const <String, double>{};

          if (budgets.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flag_rounded,
                        size: 48,
                        color: Theme.of(context).colorScheme.outline),
                    const SizedBox(height: 12),
                    const Text(
                      'No budgets yet.',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Set a monthly cap for a category to track your goals.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => _edit(context, ref, null),
                      child: const Text('Create budget'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: budgets.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final b = budgets[i];
              final cat = catById[b.categoryId];
              final spent = spend[b.categoryId] ?? 0;
              return _BudgetCard(
                budget: b,
                category: cat,
                spent: spent,
                onTap: () => _edit(context, ref, b),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Budget? existing) async {
    final cats = await ref.read(categoryRepoProvider).all(kind: CategoryKind.expense);
    if (cats.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create an expense category first.')),
      );
      return;
    }
    if (!context.mounted) return;
    final res = await showModalBottomSheet<_BResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _BudgetForm(existing: existing, categories: cats),
    );
    if (res == null) return;
    final repo = ref.read(budgetRepoProvider);
    if (res.delete && existing != null) {
      await repo.delete(existing.id);
    } else {
      await repo.upsert(res.budget);
    }
    bumpData(ref);
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.category,
    required this.spent,
    required this.onTap,
  });
  final Budget budget;
  final Category? category;
  final double spent;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final color = category != null
        ? Color(category!.color)
        : Theme.of(context).colorScheme.outline;
    final ratio = budget.amount == 0 ? 0.0 : (spent / budget.amount);
    final over = ratio > 1.0;
    final remaining = budget.amount - spent;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      category != null
                          ? iconFor(category!.icon)
                          : Icons.flag_rounded,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category?.name ?? 'Unknown',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          budget.period.label,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatMoney(spent),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: over ? AppTheme.expenseCoral : null,
                        ),
                      ),
                      Text(
                        'of ${formatMoney(budget.amount)}',
                        style: TextStyle(
                          fontSize: 11,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: ratio.clamp(0, 1).toDouble(),
                  minHeight: 8,
                  backgroundColor: color.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation(
                    over ? AppTheme.expenseCoral : color,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                over
                    ? 'Over by ${formatMoney(-remaining)}'
                    : '${formatMoney(remaining)} left',
                style: TextStyle(
                  fontSize: 12,
                  color: over
                      ? AppTheme.expenseCoral
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BResult {
  _BResult.save(this.budget) : delete = false;
  _BResult.delete(this.budget) : delete = true;
  final Budget budget;
  final bool delete;
}

class _BudgetForm extends StatefulWidget {
  const _BudgetForm({this.existing, required this.categories});
  final Budget? existing;
  final List<Category> categories;
  @override
  State<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends State<_BudgetForm> {
  static const _uuid = Uuid();
  late final _amount = TextEditingController(
    text: widget.existing?.amount.toStringAsFixed(2) ?? '0',
  );
  late String _categoryId =
      widget.existing?.categoryId ?? widget.categories.first.id;
  late BudgetPeriod _period = widget.existing?.period ?? BudgetPeriod.monthly;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .onSurfaceVariant
                    .withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.existing == null ? 'New budget' : 'Edit budget',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _categoryId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              for (final c in widget.categories)
                DropdownMenuItem(
                  value: c.id,
                  child: Row(
                    children: [
                      Icon(iconFor(c.icon),
                          color: Color(c.color), size: 18),
                      const SizedBox(width: 10),
                      Text(c.name),
                    ],
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _categoryId = v ?? _categoryId),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<BudgetPeriod>(
            initialValue: _period,
            decoration: const InputDecoration(labelText: 'Period'),
            items: BudgetPeriod.values
                .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                .toList(),
            onChanged: (v) => setState(() => _period = v ?? _period),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              if (widget.existing != null)
                TextButton.icon(
                  onPressed: () => Navigator.pop(
                      context, _BResult.delete(widget.existing!)),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                ),
              const Spacer(),
              FilledButton(
                onPressed: () {
                  final v = double.tryParse(
                          _amount.text.replaceAll(',', '.')) ??
                      0;
                  final b = Budget(
                    id: widget.existing?.id ?? _uuid.v4(),
                    categoryId: _categoryId,
                    amount: v,
                    period: _period,
                    startDate: widget.existing?.startDate ?? DateTime.now(),
                  );
                  Navigator.pop(context, _BResult.save(b));
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
