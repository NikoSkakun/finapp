import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../models/account.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../state/providers.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/icons.dart';

class AddTransactionSeed {
  AddTransactionSeed({this.type, this.accountId, this.categoryId});
  final TxType? type;
  final String? accountId;
  final String? categoryId;
}

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({this.seed, super.key});
  final AddTransactionSeed? seed;
  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  static const _uuid = Uuid();
  late TxType _type = widget.seed?.type ?? TxType.expense;
  late String? _accountId = widget.seed?.accountId;
  late String? _toAccountId;
  late String? _categoryId = widget.seed?.categoryId;
  DateTime _date = DateTime.now();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _payee = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider);
    final catsAsync = _type == TxType.income
        ? ref.watch(incomeCategoriesProvider)
        : ref.watch(expenseCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New transaction'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: accountsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (accounts) {
          _accountId ??= accounts.isNotEmpty ? accounts.first.id : null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _TypeToggle(
                value: _type,
                onChanged: (t) => setState(() => _type = t),
              ),
              const SizedBox(height: 16),
              _AmountField(
                controller: _amount,
                accent: switch (_type) {
                  TxType.income => AppTheme.incomeGreen,
                  TxType.expense => AppTheme.expenseCoral,
                  TxType.transfer => AppTheme.seed,
                },
              ),
              const SizedBox(height: 12),
              _Field(
                label: _type == TxType.transfer ? 'From account' : 'Account',
                child: _AccountDropdown(
                  accounts: accounts,
                  selectedId: _accountId,
                  onChanged: (id) => setState(() => _accountId = id),
                ),
              ),
              if (_type == TxType.transfer) ...[
                const SizedBox(height: 12),
                _Field(
                  label: 'To account',
                  child: _AccountDropdown(
                    accounts: accounts.where((a) => a.id != _accountId).toList(),
                    selectedId: _toAccountId,
                    onChanged: (id) => setState(() => _toAccountId = id),
                  ),
                ),
              ],
              if (_type != TxType.transfer) ...[
                const SizedBox(height: 12),
                _Field(
                  label: 'Category',
                  child: catsAsync.when(
                    loading: () => const SizedBox(height: 56),
                    error: (e, _) => Text('Error: $e'),
                    data: (cats) => _CategoryChips(
                      cats: cats,
                      selectedId: _categoryId,
                      onChanged: (id) => setState(() => _categoryId = id),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _Field(
                label: 'Date',
                child: InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 18),
                        const SizedBox(width: 12),
                        Text(formatDayHeader(_date)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_type != TxType.transfer)
                _Field(
                  label: 'Payee',
                  child: TextField(
                    controller: _payee,
                    decoration:
                        const InputDecoration(hintText: 'Who or where'),
                  ),
                ),
              const SizedBox(height: 12),
              _Field(
                label: 'Note',
                child: TextField(
                  controller: _note,
                  maxLines: 3,
                  decoration: const InputDecoration(hintText: 'Optional'),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _save,
                child: const Text('Save transaction'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amount.text.replaceAll(',', '.')) ?? 0;
    if (amount <= 0 || _accountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an amount and pick an account.')),
      );
      return;
    }
    if (_type == TxType.transfer && _toAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a destination account.')),
      );
      return;
    }
    final tx = Tx(
      id: _uuid.v4(),
      type: _type,
      amount: amount,
      accountId: _accountId!,
      categoryId: _type == TxType.transfer ? null : _categoryId,
      toAccountId: _type == TxType.transfer ? _toAccountId : null,
      date: _date,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      payee: _payee.text.trim().isEmpty ? null : _payee.text.trim(),
    );
    await ref.read(txRepoProvider).upsert(tx);
    bumpData(ref);
    if (!mounted) return;
    context.pop();
  }
}

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({required this.value, required this.onChanged});
  final TxType value;
  final ValueChanged<TxType> onChanged;
  @override
  Widget build(BuildContext context) {
    return SegmentedButton<TxType>(
      segments: const [
        ButtonSegment(
          value: TxType.expense,
          icon: Icon(Icons.north_east_rounded),
          label: Text('Expense'),
        ),
        ButtonSegment(
          value: TxType.income,
          icon: Icon(Icons.south_west_rounded),
          label: Text('Income'),
        ),
        ButtonSegment(
          value: TxType.transfer,
          icon: Icon(Icons.swap_horiz_rounded),
          label: Text('Transfer'),
        ),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class _AmountField extends StatelessWidget {
  const _AmountField({required this.controller, required this.accent});
  final TextEditingController controller;
  final Color accent;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 44,
          fontWeight: FontWeight.w800,
          color: accent,
        ),
        decoration: const InputDecoration(
          hintText: '0.00',
          border: InputBorder.none,
          filled: false,
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 4),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _AccountDropdown extends StatelessWidget {
  const _AccountDropdown({
    required this.accounts,
    required this.selectedId,
    required this.onChanged,
  });
  final List<Account> accounts;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: selectedId,
      decoration: const InputDecoration(border: OutlineInputBorder()),
      items: [
        for (final a in accounts)
          DropdownMenuItem(
            value: a.id,
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Color(a.color),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(iconFor(a.icon),
                      size: 14, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Text(a.name),
              ],
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.cats,
    required this.selectedId,
    required this.onChanged,
  });
  final List<Category> cats;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in cats)
          ChoiceChip(
            avatar: Icon(iconFor(c.icon),
                size: 18, color: Color(c.color)),
            label: Text(c.name),
            selected: selectedId == c.id,
            onSelected: (s) => onChanged(s ? c.id : null),
          ),
      ],
    );
  }
}
