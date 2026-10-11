import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/category_provider.dart';
import 'widgets/category_dialog.dart';
import 'widgets/category_section.dart';

class CategoryPage extends ConsumerWidget {
  const CategoryPage({super.key});

  void _showCategoryDialog(
    BuildContext context, {
    String initialType = 'expense',
  }) {
    showDialog(
      context: context,
      builder: (_) => CategoryDialog(
        initialType: initialType,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(expenseCategoriesProvider);
    final income = ref.watch(incomeCategoriesProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCategoryDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Category'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
        children: [
          CategorySection(
            title: 'Expenses',
            icon: Icons.arrow_upward_rounded,
            color: colorScheme.primary,
            categories: expenses,
            type: 'expense',
          ),
          const SizedBox(height: 32),
          CategorySection(
            title: 'Income',
            icon: Icons.arrow_downward_rounded,
            color: colorScheme.tertiary,
            categories: income,
            type: 'income',
          ),
        ],
      ),
    );
  }
}