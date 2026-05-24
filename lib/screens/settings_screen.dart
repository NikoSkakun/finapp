import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.category_rounded),
                  title: const Text('Categories'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/categories'),
                ),
                const Divider(indent: 56, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.flag_rounded),
                  title: const Text('Budgets'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/budgets'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('About Finapp'),
                  subtitle: const Text('Version 0.1.0'),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Finapp',
                    applicationVersion: '0.1.0',
                    applicationLegalese:
                        'Original personal finance app built with Flutter.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
