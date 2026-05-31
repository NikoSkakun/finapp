import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'screens/accounts_screen.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/budgets_screen.dart';
import 'screens/categories_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/shell_screen.dart';
import 'screens/spend_drag_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/transactions_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/dashboard',
    routes: [
      ShellRoute(
        builder: (context, state, child) => ShellScreen(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            pageBuilder: (c, s) => _fade(const DashboardScreen()),
          ),
          GoRoute(
            path: '/transactions',
            pageBuilder: (c, s) => _fade(const TransactionsScreen()),
          ),
          GoRoute(
            path: '/spend',
            pageBuilder: (c, s) => _fade(const SpendDragScreen()),
          ),
          GoRoute(
            path: '/stats',
            pageBuilder: (c, s) => _fade(const StatsScreen()),
          ),
          GoRoute(
            path: '/accounts',
            pageBuilder: (c, s) => _fade(const AccountsScreen()),
          ),
        ],
      ),
      GoRoute(
        path: '/add',
        builder: (c, s) {
          final extra = s.extra;
          return AddTransactionScreen(
            seed: extra is AddTransactionSeed ? extra : null,
          );
        },
      ),
      GoRoute(
        path: '/categories',
        builder: (c, s) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/budgets',
        builder: (c, s) => const BudgetsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (c, s) => const SettingsScreen(),
      ),
    ],
  );
});

CustomTransitionPage<T> _fade<T>(Widget child) => CustomTransitionPage<T>(
      child: child,
      transitionDuration: const Duration(milliseconds: 180),
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
