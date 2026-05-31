import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ShellScreen extends StatelessWidget {
  const ShellScreen({required this.child, super.key});
  final Widget child;

  static const _tabs = [
    ('/dashboard', Icons.home_rounded, 'Home'),
    ('/transactions', Icons.swap_horiz_rounded, 'Activity'),
    ('/spend', Icons.touch_app_rounded, 'Spend'),
    ('/stats', Icons.pie_chart_rounded, 'Stats'),
    ('/accounts', Icons.account_balance_wallet_rounded, 'Accounts'),
  ];

  int _indexFor(String location) {
    for (var i = 0; i < _tabs.length; i++) {
      if (location.startsWith(_tabs[i].$1)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    final idx = _indexFor(loc);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx,
        onDestinationSelected: (i) => context.go(_tabs[i].$1),
        destinations: [
          for (final t in _tabs)
            NavigationDestination(icon: Icon(t.$2), label: t.$3),
        ],
      ),
      floatingActionButton: idx == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push('/add'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add'),
            ),
    );
  }
}
