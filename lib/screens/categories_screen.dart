import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/category.dart';
import '../state/providers.dart';
import '../utils/icons.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});
  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Expense'),
            Tab(text: 'Income'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _edit(
              null,
              _tabs.index == 0 ? CategoryKind.expense : CategoryKind.income,
            ),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _CategoryList(kind: CategoryKind.expense, onTap: _edit),
          _CategoryList(kind: CategoryKind.income, onTap: _edit),
        ],
      ),
    );
  }

  Future<void> _edit(Category? existing, CategoryKind kind) async {
    final res = await showModalBottomSheet<_CatResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CatForm(existing: existing, defaultKind: kind),
    );
    if (res == null) return;
    final repo = ref.read(categoryRepoProvider);
    if (res.delete && existing != null) {
      await repo.delete(existing.id);
    } else {
      await repo.upsert(res.category);
    }
    bumpData(ref);
  }
}

class _CategoryList extends ConsumerWidget {
  const _CategoryList({required this.kind, required this.onTap});
  final CategoryKind kind;
  final void Function(Category, CategoryKind) onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(
      kind == CategoryKind.expense
          ? expenseCategoriesProvider
          : incomeCategoriesProvider,
    );
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (cats) {
        if (cats.isEmpty) {
          return const Center(child: Text('No categories yet.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: cats.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final c = cats[i];
            return Card(
              child: ListTile(
                shape:
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Color(c.color).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child:
                      Icon(iconFor(c.icon), color: Color(c.color)),
                ),
                title: Text(c.name),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onTap(c, kind),
              ),
            );
          },
        );
      },
    );
  }
}

class _CatResult {
  _CatResult.save(this.category) : delete = false;
  _CatResult.delete(this.category) : delete = true;
  final Category category;
  final bool delete;
}

class _CatForm extends StatefulWidget {
  const _CatForm({this.existing, required this.defaultKind});
  final Category? existing;
  final CategoryKind defaultKind;
  @override
  State<_CatForm> createState() => _CatFormState();
}

class _CatFormState extends State<_CatForm> {
  static const _uuid = Uuid();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late CategoryKind _kind = widget.existing?.kind ?? widget.defaultKind;
  late String _icon = widget.existing?.icon ?? 'cart';
  late int _color = widget.existing?.color ?? palette[2];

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
            widget.existing == null ? 'New category' : 'Edit category',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          SegmentedButton<CategoryKind>(
            segments: const [
              ButtonSegment(value: CategoryKind.expense, label: Text('Expense')),
              ButtonSegment(value: CategoryKind.income, label: Text('Income')),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: 16),
          const _LabelMini('Icon'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in availableIconTokens)
                GestureDetector(
                  onTap: () => setState(() => _icon = t),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _icon == t
                          ? Theme.of(context).colorScheme.primaryContainer
                          : Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(iconFor(t)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const _LabelMini('Color'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in palette)
                GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == c
                            ? Theme.of(context).colorScheme.onSurface
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              if (widget.existing != null)
                TextButton.icon(
                  onPressed: () => Navigator.pop(
                    context,
                    _CatResult.delete(widget.existing!),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                ),
              const Spacer(),
              FilledButton(
                onPressed: () {
                  final c = Category(
                    id: widget.existing?.id ?? _uuid.v4(),
                    name: _name.text.trim().isEmpty
                        ? 'Untitled'
                        : _name.text.trim(),
                    kind: _kind,
                    color: _color,
                    icon: _icon,
                    sortOrder: widget.existing?.sortOrder ?? 0,
                  );
                  Navigator.pop(context, _CatResult.save(c));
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

class _LabelMini extends StatelessWidget {
  const _LabelMini(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(
          text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}
