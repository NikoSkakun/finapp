import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/account.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../state/providers.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/icons.dart';

class TransactionTile extends ConsumerWidget {
  const TransactionTile({required this.tx, super.key});
  final Tx tx;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider).valueOrNull ?? const <Account>[];
    final cats = ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];
    final accountById = {for (final a in accounts) a.id: a};
    final catById = {for (final c in cats) c.id: c};

    final account = accountById[tx.accountId];
    final toAccount =
        tx.toAccountId == null ? null : accountById[tx.toAccountId!];
    final cat = tx.categoryId == null ? null : catById[tx.categoryId!];

    final Color color;
    final IconData icon;
    final String title;
    final String subtitle;
    final String amountText;
    final Color amountColor;

    switch (tx.type) {
      case TxType.expense:
        color = cat != null
            ? Color(cat.color)
            : Theme.of(context).colorScheme.outline;
        icon = cat != null ? iconFor(cat.icon) : Icons.help_outline_rounded;
        title = tx.payee?.isNotEmpty == true
            ? tx.payee!
            : (cat?.name ?? 'Expense');
        subtitle = [
          if (cat != null && tx.payee?.isNotEmpty == true) cat.name,
          if (account != null) account.name,
          if (tx.note != null) tx.note!,
        ].join(' · ');
        amountText = '−${formatMoney(tx.amount, currency: account?.currency ?? "USD")}';
        amountColor = AppTheme.expenseCoral;
        break;
      case TxType.income:
        color = cat != null
            ? Color(cat.color)
            : AppTheme.incomeGreen;
        icon = cat != null ? iconFor(cat.icon) : Icons.south_west_rounded;
        title = tx.payee?.isNotEmpty == true
            ? tx.payee!
            : (cat?.name ?? 'Income');
        subtitle = [
          if (cat != null && tx.payee?.isNotEmpty == true) cat.name,
          if (account != null) account.name,
          if (tx.note != null) tx.note!,
        ].join(' · ');
        amountText = '+${formatMoney(tx.amount, currency: account?.currency ?? "USD")}';
        amountColor = AppTheme.incomeGreen;
        break;
      case TxType.transfer:
        color = AppTheme.seed;
        icon = Icons.swap_horiz_rounded;
        title = 'Transfer';
        subtitle = [
          if (account != null && toAccount != null)
            '${account.name} → ${toAccount.name}',
          if (tx.note != null) tx.note!,
        ].join(' · ');
        amountText = formatMoney(
          tx.amount,
          currency: account?.currency ?? 'USD',
        );
        amountColor = Theme.of(context).colorScheme.onSurface;
        break;
    }

    return InkWell(
      onTap: () => _showActions(context, ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            Text(
              amountText,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showActions(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(ctx)
                    .colorScheme
                    .onSurfaceVariant
                    .withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Delete'),
              onTap: () async {
                await ref.read(txRepoProvider).delete(tx.id);
                bumpData(ref);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }
}
