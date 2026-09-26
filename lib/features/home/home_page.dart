import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../providers/home_provider.dart';
import '../../providers/transaction_provider.dart';
import '../transactions/add_transaction_page.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();

    final monthName = DateFormat('MMMM yyyy').format(now);

    final greeting = _getGreeting(now.hour);

    final expense = ref.watch(currentMonthExpenseProvider);
    final income = ref.watch(currentMonthIncomeProvider);
    final net = ref.watch(currentMonthNetProvider);

    final recentTransactions =
    ref.watch(recentTransactionsProvider);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(currentMonthExpenseProvider);
            ref.invalidate(currentMonthIncomeProvider);
            ref.invalidate(currentMonthNetProvider);
            ref.invalidate(recentTransactionsProvider);

            await Future.wait([
              ref.read(currentMonthExpenseProvider.future),
              ref.read(currentMonthIncomeProvider.future),
              ref.read(currentMonthNetProvider.future),
              ref.read(recentTransactionsProvider.future),
            ]);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  120,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _Header(
                      greeting: greeting,
                      monthName: monthName,
                    ),

                    const SizedBox(height: 24),

                    _MonthlyOverviewCard(
                      expense: expense,
                      income: income,
                      net: net,
                      monthName: monthName,
                    ),

                    const SizedBox(height: 24),

                    const _SectionTitle(
                      title: 'Quick actions',
                    ),

                    const SizedBox(height: 12),

                    const _QuickActions(),

                    const SizedBox(height: 28),

                    _RecentTransactionsSection(
                      transactions: recentTransactions,
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getGreeting(int hour) {
    if (hour < 12) {
      return 'Good morning';
    }

    if (hour < 17) {
      return 'Good afternoon';
    }

    return 'Good evening';
  }
}

class _Header extends StatelessWidget {
  final String greeting;
  final String monthName;

  const _Header({
    required this.greeting,
    required this.monthName,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Your finances',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          monthName,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _MonthlyOverviewCard extends StatelessWidget {
  final AsyncValue<int> expense;
  final AsyncValue<int> income;
  final AsyncValue<int> net;
  final String monthName;

  const _MonthlyOverviewCard({
    required this.expense,
    required this.income,
    required this.net,
    required this.monthName,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            monthName,
            style: theme.textTheme.titleSmall?.copyWith(
              color: Colors.white.withOpacity(0.75),
            ),
          ),

          const SizedBox(height: 8),

          net.when(
            data: (value) => Text(
              _formatAmount(value),
              style: theme.textTheme.headlineLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            loading: () => const _AmountLoading(),
            error: (_, __) => const Text(
              '—',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
              ),
            ),
          ),

          Text(
            'Net this month',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.75),
            ),
          ),

          const SizedBox(height: 24),

          Row(
            children: [
              Expanded(
                child: _OverviewValue(
                  icon: Icons.arrow_downward_rounded,
                  label: 'Expenses',
                  value: expense,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _OverviewValue(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Income',
                  value: income,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatAmount(int amountMinor) {
    final amount = amountMinor / 100;

    return NumberFormat.currency(
      symbol: 'NPR ',
      decimalDigits: 2,
    ).format(amount);
  }
}

class _OverviewValue extends StatelessWidget {
  final IconData icon;
  final String label;
  final AsyncValue<int> value;

  const _OverviewValue({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: Colors.white.withOpacity(0.75),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(
                color: Colors.white.withOpacity(0.75),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        value.when(
          data: (amount) => Text(
            _formatAmount(amount),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          loading: () => const _AmountLoading(),
          error: (_, __) => const Text(
            '—',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
        ),
      ],
    );
  }

  String _formatAmount(int amountMinor) {
    final amount = amountMinor / 100;

    return NumberFormat.currency(
      symbol: 'NPR ',
      decimalDigits: 2,
    ).format(amount);
  }
}

class _AmountLoading extends StatelessWidget {
  const _AmountLoading();

  @override
  Widget build(BuildContext context) {
    return Text(
      '...',
      style: TextStyle(
        color: Colors.white.withOpacity(0.7),
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionButton(
            icon: Icons.remove_rounded,
            label: 'Expense',
            color: Theme.of(context).colorScheme.primary,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AddTransactionPage(
                    type: 'expense',
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _QuickActionButton(
            icon: Icons.add_rounded,
            label: 'Income',
            color: Theme.of(context).colorScheme.secondary,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AddTransactionPage(
                    type: 'income',
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.10),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: color,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'Add $label',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _RecentTransactionsSection extends StatelessWidget {
  final AsyncValue<List<Transaction>> transactions;

  const _RecentTransactionsSection({
    required this.transactions,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _SectionTitle(
              title: 'Recent transactions',
            ),
            TextButton(
              onPressed: () {},
              child: const Text('View all'),
            ),
          ],
        ),

        const SizedBox(height: 8),

        transactions.when(
          data: (items) {
            if (items.isEmpty) {
              return const _EmptyTransactions();
            }

            return Column(
              children: items
                  .take(5)
                  .map(
                    (transaction) => _TransactionTile(
                  transaction: transaction,
                ),
              )
                  .toList(),
            );
          },
          loading: () => const _TransactionsLoading(),
          error: (_, __) => const _TransactionsError(),
        ),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final Transaction transaction;

  const _TransactionTile({
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.type == 'expense';

    final color = isExpense
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.secondary;

    final amount =
        transaction.amountMinor / 100;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: 2,
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            isExpense
                ? Icons.arrow_downward_rounded
                : Icons.arrow_upward_rounded,
            color: color,
          ),
        ),
        title: Text(
          transaction.merchant ??
              (isExpense ? 'Expense' : 'Income'),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          DateFormat('MMM d').format(
            transaction.transactionDate,
          ),
        ),
        trailing: Text(
          '${isExpense ? '-' : '+'} '
              '${NumberFormat.currency(
            symbol: 'NPR ',
            decimalDigits: 2,
          ).format(amount)}',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 32,
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 42,
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'No transactions yet',
            style: Theme.of(context)
                .textTheme
                .titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Your recent activity will appear here.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionsLoading extends StatelessWidget {
  const _TransactionsLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

class _TransactionsError extends StatelessWidget {
  const _TransactionsError();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        'Unable to load transactions.',
        style: Theme.of(context)
            .textTheme
            .bodyMedium,
      ),
    );
  }
}