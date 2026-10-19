import 'package:artha_cashflow/features/settings/widgets/expressive_bits.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/widgets/app_app_bar.dart';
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
      builder: (_) => CategoryDialog(initialType: initialType),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(expenseCategoriesProvider);
    final incomeAsync = ref.watch(incomeCategoriesProvider);
    final scheme = Theme.of(context).colorScheme;

    final expenses = expensesAsync.value ?? const <Category>[];
    final income = incomeAsync.value ?? const <Category>[];

    final bothResolved = expensesAsync.hasValue && incomeAsync.hasValue;
    final isEmpty = bothResolved && expenses.isEmpty && income.isEmpty;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'Categories'),
      floatingActionButton: ScallopFab(
        onPressed: () => _showCategoryDialog(context),
        semanticLabel: 'Add category',
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            bottomNavClearance(context),
          ),
          children: [
            const _Headline(),
            const SizedBox(height: 20),

            if (!isEmpty && bothResolved) ...[
              if (!isEmpty && bothResolved) ...[
                _CategoriesHero(
                  expenseCount: expenses.length,
                  incomeCount: income.length,
                ),
                const SizedBox(height: 28),
              ],
              const SizedBox(height: 28),
            ],

            if (isEmpty)
              _EmptyState(onAdd: () => _showCategoryDialog(context))
            else ...[
              CategorySection(
                title: 'Expenses',
                icon: Icons.arrow_upward_rounded,
                color: scheme.primary,
                categories: expensesAsync,
                type: 'expense',
              ),
              const SizedBox(height: 32),
              CategorySection(
                title: 'Income',
                icon: Icons.arrow_downward_rounded,
                color: scheme.tertiary,
                categories: incomeAsync,
                type: 'income',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

double bottomNavClearance(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom + 124;

class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Know your money.',
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'The categories that shape how you spend and save.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoriesHero extends StatelessWidget {
  final int expenseCount;
  final int incomeCount;

  const _CategoriesHero({
    required this.expenseCount,
    required this.incomeCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.tertiaryContainer,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(36)),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your categories',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$expenseCount + $incomeCount',
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: onContainer,
                        fontSize: 32,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'expenses · income',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onContainer.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 88,
                height: 88,
                decoration: ShapeDecoration(
                  color: scheme.tertiary.withValues(alpha: 0.22),
                  shape: kScallop,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.category_rounded,
                  size: 40,
                  color: onContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HeroPill(
                icon: Icons.arrow_upward_rounded,
                label: '$expenseCount expenses',
                color: onContainer,
              ),
              HeroPill(
                icon: Icons.arrow_downward_rounded,
                label: '$incomeCount income',
                color: onContainer,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: ShapeDecoration(
              color: scheme.primaryContainer,
              shape: kScallop,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.category_rounded,
              size: 52,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No categories yet',
            style: m3e.typography.emphasized.titleMedium.copyWith(
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Add your first expense or income category to start tracking.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.tonalIcon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Category'),
          ),
        ],
      ),
    );
  }
}