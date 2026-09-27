import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../providers/home_provider.dart';
import '../transactions/add_transaction_page.dart';

enum DateFilterOption {
  today,
  last30Days,
  currentMonth,
  custom,
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  DateFilterOption _selectedFilter =
      DateFilterOption.currentMonth;

  DateTimeRange? _customDateRange;

  HomeDateRange _getDateRange() {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    switch (_selectedFilter) {
      case DateFilterOption.today:
        return HomeDateRange(
          start: today,
          end: today.add(
            const Duration(days: 1),
          ),
        );

      case DateFilterOption.last30Days:
        return HomeDateRange(
          start: today.subtract(
            const Duration(days: 29),
          ),
          end: today.add(
            const Duration(days: 1),
          ),
        );

      case DateFilterOption.currentMonth:
        return HomeDateRange(
          start: DateTime(
            now.year,
            now.month,
            1,
          ),
          end: DateTime(
            now.year,
            now.month + 1,
            1,
          ),
        );

      case DateFilterOption.custom:
        if (_customDateRange != null) {
          final start = DateTime(
            _customDateRange!.start.year,
            _customDateRange!.start.month,
            _customDateRange!.start.day,
          );

          final end = DateTime(
            _customDateRange!.end.year,
            _customDateRange!.end.month,
            _customDateRange!.end.day,
          ).add(
            const Duration(days: 1),
          );

          return HomeDateRange(
            start: start,
            end: end,
          );
        }

        return HomeDateRange(
          start: DateTime(
            now.year,
            now.month,
            1,
          ),
          end: DateTime(
            now.year,
            now.month + 1,
            1,
          ),
        );
    }
  }

  String _getCustomRangeLabel() {
    if (_customDateRange == null) {
      return 'Custom';
    }

    final start = _customDateRange!.start;
    final end = _customDateRange!.end;

    if (start.year == end.year &&
        start.month == end.month &&
        start.day == end.day) {
      return DateFormat('MMM d').format(start);
    }

    if (start.year == end.year) {
      return '${DateFormat('MMM d').format(start)}'
          ' – '
          '${DateFormat('MMM d').format(end)}';
    }

    return '${DateFormat('MMM d, yy').format(start)}'
        ' – '
        '${DateFormat('MMM d, yy').format(end)}';
  }

  String _getSelectedFilterLabel() {
    switch (_selectedFilter) {
      case DateFilterOption.today:
        return 'Today';

      case DateFilterOption.last30Days:
        return '30 Days';

      case DateFilterOption.currentMonth:
        return 'This Month';

      case DateFilterOption.custom:
        return _getCustomRangeLabel();
    }
  }

  Future<void> _selectCustomRange() async {
    final now = DateTime.now();

    final pickedStart = await showDatePicker(
      context: context,
      initialDate: _customDateRange?.start ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
      helpText: 'Select start date',
    );

    if (pickedStart == null || !mounted) {
      return;
    }

    final pickedEnd = await showDatePicker(
      context: context,
      initialDate: _customDateRange?.end ?? pickedStart,
      firstDate: pickedStart,
      lastDate: now,
      helpText: 'Select end date',
    );

    if (pickedEnd == null) {
      return;
    }

    setState(() {
      _customDateRange = DateTimeRange(
        start: DateTime(
          pickedStart.year,
          pickedStart.month,
          pickedStart.day,
        ),
        end: DateTime(
          pickedEnd.year,
          pickedEnd.month,
          pickedEnd.day,
        ),
      );

      _selectedFilter = DateFilterOption.custom;
    });
  }

  void _selectFilter(DateFilterOption filter) {
    if (filter == DateFilterOption.custom) {
      _selectCustomRange();
      return;
    }

    setState(() {
      _selectedFilter = filter;
    });
  }

  Future<void> _refresh() async {
    final range = _getDateRange();

    ref.invalidate(
      homeOverviewProvider(range),
    );

    await ref.read(
      homeOverviewProvider(range).future,
    );
  }

  @override
  Widget build(BuildContext context) {
    final range = _getDateRange();

    final overview = ref.watch(
      homeOverviewProvider(range),
    );

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics:
            const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    20,
                    20,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dashboard',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                          fontWeight:
                          FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Track your financial flow',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    16,
                    20,
                    0,
                  ),
                  child: _DateFilterStrip(
                    selectedFilter:
                    _selectedFilter,
                    customRangeLabel:
                    _getCustomRangeLabel(),
                    onFilterChanged:
                    _selectFilter,
                  ),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  120,
                ),
                sliver: SliverList(
                  delegate:
                  SliverChildListDelegate([
                    _OverviewCard(
                      overview: overview,
                      filterLabel:
                      _getSelectedFilterLabel(),
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle(
                      title: 'Quick actions',
                    ),
                    const SizedBox(height: 12),
                    const _QuickActions(),
                    const SizedBox(height: 32),
                    _RecentTransactionsSection(
                      transactions: overview,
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
}

class _DateFilterStrip extends StatelessWidget {
  final DateFilterOption selectedFilter;
  final String customRangeLabel;
  final ValueChanged<DateFilterOption>
  onFilterChanged;

  const _DateFilterStrip({
    required this.selectedFilter,
    required this.customRangeLabel,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _FilterChip(
            label: 'Today',
            option: DateFilterOption.today,
            selectedFilter: selectedFilter,
            onSelected: onFilterChanged,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FilterChip(
            label: '30 Days',
            option: DateFilterOption.last30Days,
            selectedFilter: selectedFilter,
            onSelected: onFilterChanged,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FilterChip(
            label: 'Month',
            option: DateFilterOption.currentMonth,
            selectedFilter: selectedFilter,
            onSelected: onFilterChanged,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FilterChip(
            label: customRangeLabel,
            option: DateFilterOption.custom,
            selectedFilter: selectedFilter,
            onSelected: onFilterChanged,
            icon: Icons.calendar_month_rounded,
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final DateFilterOption option;
  final DateFilterOption selectedFilter;
  final ValueChanged<DateFilterOption>
  onSelected;
  final IconData? icon;

  const _FilterChip({
    required this.label,
    required this.option,
    required this.selectedFilter,
    required this.onSelected,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final isSelected =
        selectedFilter == option;

    return Material(
      color: isSelected
          ? colorScheme.primary.withOpacity(0.12)
          : colorScheme.surfaceContainerLow,
      borderRadius:
      BorderRadius.circular(12),
      child: InkWell(
        onTap: () => onSelected(option),
        borderRadius:
        BorderRadius.circular(12),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(
            horizontal: 6,
          ),
          decoration: BoxDecoration(
            borderRadius:
            BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? colorScheme.primary
                  : colorScheme.outline
                  .withOpacity(0.2),
            ),
          ),
          child: Row(
            mainAxisAlignment:
            MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme
                      .onSurfaceVariant,
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow:
                  TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight:
                    FontWeight.w600,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme
                        .onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final AsyncValue<HomeOverview> overview;
  final String filterLabel;

  const _OverviewCard({
    required this.overview,
    required this.filterLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius:
        BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary
                .withOpacity(0.25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: overview.when(
        loading: () => _buildContent(
          context,
          expense: null,
          income: null,
          net: null,
        ),
        error: (_, __) => _buildContent(
          context,
          expense: null,
          income: null,
          net: null,
          hasError: true,
        ),
        data: (data) => _buildContent(
          context,
          expense: data.expense,
          income: data.income,
          net: data.net,
        ),
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, {
        required int? expense,
        required int? income,
        required int? net,
        bool hasError = false,
      }) {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Expanded(
              child: hasError
                  ? const Text(
                'Unable to load',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight:
                  FontWeight.w700,
                ),
              )
                  : net == null
                  ? const _AmountLoading()
                  : Text(
                _formatAmount(net),
                style:
                const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight:
                  FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding:
              const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: Colors.white
                    .withOpacity(0.12),
                borderRadius:
                BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize:
                MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints:
                    const BoxConstraints(
                      maxWidth: 120,
                    ),
                    child: Text(
                      filterLabel,
                      maxLines: 1,
                      overflow:
                      TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white
                            .withOpacity(0.9),
                        fontSize: 12,
                        fontWeight:
                        FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        Divider(
          color:
          Colors.white.withOpacity(0.15),
          height: 1,
        ),

        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: _OverviewValue(
                icon:
                Icons.arrow_downward_rounded,
                label: 'Expenses',
                value: expense,
              ),
            ),
            Container(
              height: 32,
              width: 1,
              color:
              Colors.white.withOpacity(0.15),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _OverviewValue(
                icon:
                Icons.arrow_upward_rounded,
                label: 'Income',
                value: income,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatAmount(int amountMinor) {
    return NumberFormat.currency(
      symbol: 'NPR ',
      decimalDigits: 2,
    ).format(amountMinor / 100);
  }
}

class _OverviewValue extends StatelessWidget {
  final IconData icon;
  final String label;
  final int? value;

  const _OverviewValue({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 15,
              color:
              Colors.white.withOpacity(0.75),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.white
                    .withOpacity(0.75),
                fontSize: 12,
                fontWeight:
                FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (value == null)
          const _AmountLoading()
        else
          Text(
            _formatAmount(value!),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight:
              FontWeight.w700,
            ),
          ),
      ],
    );
  }

  String _formatAmount(int amountMinor) {
    return NumberFormat.currency(
      symbol: 'NPR ',
      decimalDigits: 2,
    ).format(amountMinor / 100);
  }
}

class _AmountLoading extends StatelessWidget {
  const _AmountLoading();

  @override
  Widget build(BuildContext context) {
    return Text(
      '...',
      style: TextStyle(
        color:
        Colors.white.withOpacity(0.7),
        fontSize: 18,
        fontWeight:
        FontWeight.w600,
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: _QuickActionButton(
            icon: Icons.remove_rounded,
            label: 'Expense',
            color: colorScheme.primary,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                  const AddTransactionPage(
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
            color: colorScheme.tertiary,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                  const AddTransactionPage(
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

class _QuickActionButton
    extends StatelessWidget {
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
      borderRadius:
      BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius:
        BorderRadius.circular(16),
        child: Padding(
          padding:
          const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          child: Row(
            mainAxisAlignment:
            MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Add $label',
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight:
                  FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle
    extends StatelessWidget {
  final String title;

  const _SectionTitle({
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context)
          .textTheme
          .titleMedium
          ?.copyWith(
        fontWeight:
        FontWeight.w700,
      ),
    );
  }
}

class _RecentTransactionsSection
    extends StatelessWidget {
  final AsyncValue<HomeOverview> transactions;

  const _RecentTransactionsSection({
    required this.transactions,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment:
          MainAxisAlignment.spaceBetween,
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
          loading: () =>
          const _TransactionsLoading(),
          error: (_, __) =>
          const _TransactionsError(),
          data: (overview) {
            if (overview.transactions
                .isEmpty) {
              return const _EmptyTransactions();
            }

            return Column(
              children: overview.transactions
                  .take(5)
                  .map(
                    (transaction) =>
                    _TransactionTile(
                      transaction:
                      transaction,
                    ),
              )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _TransactionTile
    extends StatelessWidget {
  final Transaction transaction;

  const _TransactionTile({
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final isExpense =
        transaction.type == 'expense';

    final color = isExpense
        ? colorScheme.primary
        : colorScheme.tertiary;

    final amount =
        transaction.amountMinor / 100;

    return Padding(
      padding:
      const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colorScheme
            .surfaceContainerLow,
        borderRadius:
        BorderRadius.circular(16),
        child: InkWell(
          borderRadius:
          BorderRadius.circular(16),
          onTap: () {},
          child: Padding(
            padding:
            const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration:
                  BoxDecoration(
                    color: color
                        .withOpacity(0.10),
                    borderRadius:
                    BorderRadius.circular(
                      12,
                    ),
                  ),
                  child: Icon(
                    isExpense
                        ? Icons
                        .arrow_downward_rounded
                        : Icons
                        .arrow_upward_rounded,
                    color: color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                    children: [
                      Text(
                        transaction.merchant ??
                            (isExpense
                                ? 'Expense'
                                : 'Income'),
                        style:
                        const TextStyle(
                          fontWeight:
                          FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(
                        height: 2,
                      ),
                      Text(
                        DateFormat(
                          'MMM d, yyyy',
                        ).format(
                          transaction
                              .transactionDate,
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${isExpense ? '-' : '+'} '
                      '${NumberFormat.currency(
                    symbol: 'NPR ',
                    decimalDigits: 2,
                  ).format(amount)}',
                  style: TextStyle(
                    color: color,
                    fontWeight:
                    FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyTransactions
    extends StatelessWidget {
  const _EmptyTransactions();

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding:
      const EdgeInsets.symmetric(
        vertical: 32,
      ),
      decoration: BoxDecoration(
        color: colorScheme
            .surfaceContainerHighest
            .withOpacity(0.2),
        borderRadius:
        BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outline
              .withOpacity(0.15),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 38,
            color: colorScheme
                .onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'No transactions in this period',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(
              fontWeight:
              FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Try another date range.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(
              color: colorScheme
                  .onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionsLoading
    extends StatelessWidget {
  const _TransactionsLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding:
      EdgeInsets.symmetric(
        vertical: 24,
      ),
      child: Center(
        child:
        CircularProgressIndicator(
          strokeWidth: 2,
        ),
      ),
    );
  }
}

class _TransactionsError
    extends StatelessWidget {
  const _TransactionsError();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
      const EdgeInsets.symmetric(
        vertical: 24,
      ),
      child: Text(
        'Unable to load transactions.',
        style: TextStyle(
          color: Theme.of(context)
              .colorScheme
              .error,
        ),
      ),
    );
  }
}