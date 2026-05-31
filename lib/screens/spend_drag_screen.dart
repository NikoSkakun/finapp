import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/account.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../state/providers.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/icons.dart';

/// Drag from an account "coin" onto a category target to record an
/// expense. Drag onto another account to transfer. Drag a category onto
/// an account to log income (because it's intuitive once you try it).
class SpendDragScreen extends ConsumerStatefulWidget {
  const SpendDragScreen({super.key});

  @override
  ConsumerState<SpendDragScreen> createState() => _SpendDragScreenState();
}

class _SpendDragScreenState extends ConsumerState<SpendDragScreen> {
  static const _uuid = Uuid();

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider);
    final balancesAsync = ref.watch(balancesProvider);
    final expenseCatsAsync = ref.watch(expenseCategoriesProvider);
    final incomeCatsAsync = ref.watch(incomeCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Spend'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(28),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              'Drag an account onto a category to spend. Drag onto another '
              'account to transfer.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ),
      ),
      body: accountsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (accounts) {
          final balances = balancesAsync.valueOrNull ?? const {};
          final expenseCats = expenseCatsAsync.valueOrNull ?? const [];
          final incomeCats = incomeCatsAsync.valueOrNull ?? const [];
          return Column(
            children: [
              Expanded(
                child: _CategoryGrid(
                  expenseCats: expenseCats,
                  incomeCats: incomeCats,
                  accounts: accounts,
                  onAccountToCategory: _onAccountToCategory,
                ),
              ),
              const Divider(height: 1),
              SizedBox(
                height: 168,
                child: _AccountStrip(
                  accounts: accounts,
                  balances: balances,
                  onAccountToAccount: _onAccountToAccount,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _onAccountToCategory(Account a, Category c) async {
    HapticFeedback.mediumImpact();
    final amount = await _askAmount(
      title: c.kind == CategoryKind.expense
          ? 'Spend from ${a.name}'
          : 'Income to ${a.name}',
      subtitle: c.name,
      accentColor: Color(c.color),
    );
    if (amount == null || amount <= 0) return;
    await ref.read(txRepoProvider).upsert(
          Tx(
            id: _uuid.v4(),
            type: c.kind == CategoryKind.expense
                ? TxType.expense
                : TxType.income,
            amount: amount,
            accountId: a.id,
            categoryId: c.id,
            date: DateTime.now(),
          ),
        );
    bumpData(ref);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${c.kind == CategoryKind.expense ? "Spent" : "Received"} '
          '${formatMoney(amount)} · ${c.name}',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _onAccountToAccount(Account from, Account to) async {
    if (from.id == to.id) return;
    HapticFeedback.mediumImpact();
    final amount = await _askAmount(
      title: 'Transfer',
      subtitle: '${from.name} → ${to.name}',
      accentColor: AppTheme.seed,
    );
    if (amount == null || amount <= 0) return;
    await ref.read(txRepoProvider).upsert(
          Tx(
            id: _uuid.v4(),
            type: TxType.transfer,
            amount: amount,
            accountId: from.id,
            toAccountId: to.id,
            date: DateTime.now(),
          ),
        );
    bumpData(ref);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Transferred ${formatMoney(amount)} · ${from.name} → ${to.name}',
        ),
      ),
    );
  }

  Future<double?> _askAmount({
    required String title,
    required String subtitle,
    required Color accentColor,
  }) async {
    final controller = TextEditingController();
    final noteController = TextEditingController();
    final result = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _AmountSheet(
        title: title,
        subtitle: subtitle,
        accentColor: accentColor,
        controller: controller,
        noteController: noteController,
      ),
    );
    controller.dispose();
    noteController.dispose();
    return result;
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.expenseCats,
    required this.incomeCats,
    required this.accounts,
    required this.onAccountToCategory,
  });
  final List<Category> expenseCats;
  final List<Category> incomeCats;
  final List<Account> accounts;
  final Future<void> Function(Account, Category) onAccountToCategory;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      children: [
        _GroupLabel(text: 'Expense'),
        const SizedBox(height: 8),
        _CatGrid(cats: expenseCats, onDrop: onAccountToCategory),
        const SizedBox(height: 20),
        _GroupLabel(text: 'Income'),
        const SizedBox(height: 8),
        _CatGrid(cats: incomeCats, onDrop: onAccountToCategory),
      ],
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
}

class _CatGrid extends StatelessWidget {
  const _CatGrid({required this.cats, required this.onDrop});
  final List<Category> cats;
  final Future<void> Function(Account, Category) onDrop;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.9,
      ),
      itemCount: cats.length,
      itemBuilder: (_, i) => _CategoryTarget(category: cats[i], onDrop: onDrop),
    );
  }
}

class _CategoryTarget extends StatefulWidget {
  const _CategoryTarget({required this.category, required this.onDrop});
  final Category category;
  final Future<void> Function(Account, Category) onDrop;

  @override
  State<_CategoryTarget> createState() => _CategoryTargetState();
}

class _CategoryTargetState extends State<_CategoryTarget> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final color = Color(widget.category.color);
    return DragTarget<Account>(
      onWillAcceptWithDetails: (_) {
        setState(() => _hovering = true);
        HapticFeedback.selectionClick();
        return true;
      },
      onLeave: (_) => setState(() => _hovering = false),
      onAcceptWithDetails: (d) {
        setState(() => _hovering = false);
        widget.onDrop(d.data, widget.category);
      },
      builder: (ctx, _, __) {
        return AnimatedScale(
          duration: const Duration(milliseconds: 150),
          scale: _hovering ? 1.08 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: _hovering
                  ? color.withValues(alpha: 0.22)
                  : color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _hovering
                    ? color
                    : color.withValues(alpha: 0.0),
                width: 2,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(iconFor(widget.category.icon), color: color, size: 26),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    widget.category.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AccountStrip extends StatelessWidget {
  const _AccountStrip({
    required this.accounts,
    required this.balances,
    required this.onAccountToAccount,
  });
  final List<Account> accounts;
  final Map<String, double> balances;
  final Future<void> Function(Account, Account) onAccountToAccount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: accounts.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, i) => _AccountCoin(
          account: accounts[i],
          balance: balances[accounts[i].id] ?? accounts[i].openingBalance,
          onAccountToAccount: onAccountToAccount,
        ),
      ),
    );
  }
}

class _AccountCoin extends StatefulWidget {
  const _AccountCoin({
    required this.account,
    required this.balance,
    required this.onAccountToAccount,
  });
  final Account account;
  final double balance;
  final Future<void> Function(Account, Account) onAccountToAccount;

  @override
  State<_AccountCoin> createState() => _AccountCoinState();
}

class _AccountCoinState extends State<_AccountCoin> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final color = Color(widget.account.color);
    final coin = _Coin(account: widget.account, color: color);
    return DragTarget<Account>(
      onWillAcceptWithDetails: (d) {
        if (d.data.id == widget.account.id) return false;
        setState(() => _hovering = true);
        HapticFeedback.selectionClick();
        return true;
      },
      onLeave: (_) => setState(() => _hovering = false),
      onAcceptWithDetails: (d) {
        setState(() => _hovering = false);
        widget.onAccountToAccount(d.data, widget.account);
      },
      builder: (ctx, _, __) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LongPressDraggable<Account>(
              data: widget.account,
              delay: const Duration(milliseconds: 120),
              hapticFeedbackOnStart: true,
              feedback: Material(
                color: Colors.transparent,
                child: Transform.scale(
                  scale: 1.15,
                  child: _Coin(account: widget.account, color: color),
                ),
              ),
              childWhenDragging: Opacity(opacity: 0.35, child: coin),
              child: AnimatedScale(
                duration: const Duration(milliseconds: 150),
                scale: _hovering ? 1.1 : 1.0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _hovering ? color : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: coin,
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 88,
              child: Column(
                children: [
                  Text(
                    widget.account.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    formatCompactMoney(
                      widget.balance,
                      currency: widget.account.currency,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Coin extends StatelessWidget {
  const _Coin({required this.account, required this.color});
  final Account account;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [color, Color.lerp(color, Colors.black, 0.18) ?? color],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(iconFor(account.icon), color: Colors.white, size: 28),
    );
  }
}

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.controller,
    required this.noteController,
  });
  final String title;
  final String subtitle;
  final Color accentColor;
  final TextEditingController controller;
  final TextEditingController noteController;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color:
                    Theme.of(context).colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.4,
                        ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(widget.title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  )),
          const SizedBox(height: 2),
          Text(widget.subtitle,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              )),
          const SizedBox(height: 20),
          TextField(
            controller: widget.controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
            decoration: const InputDecoration(
              hintText: '0.00',
              border: InputBorder.none,
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: widget.noteController,
            decoration: const InputDecoration(hintText: 'Note (optional)'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.accentColor),
            onPressed: _submit,
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _submit() {
    final v = double.tryParse(widget.controller.text.replaceAll(',', '.'));
    Navigator.of(context).pop(v);
  }
}
