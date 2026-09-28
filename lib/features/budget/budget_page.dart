import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' as drift;

import '../../core/database/app_database.dart';
import '../../providers/budget_provider.dart';
import '../../providers/budget_controller.dart';
import '../../providers/category_provider.dart';
import '../../providers/dao_providers.dart';

enum BudgetPeriod {
  weekly,
  monthly,
  yearly,
  custom,
}

class BudgetPage extends ConsumerWidget {
  const BudgetPage({super.key});

  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {
    final budgets = ref.watch(activeBudgetsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Budgets',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: FloatingActionButton.extended(
          onPressed: () {
            _showBudgetSheet(context);
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add budget'),
        ),
      ),
      body: budgets.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
          ),
        ),
        error: (_, __) => Center(
          child: Text(
            'Unable to load budgets.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const _EmptyBudgets();
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(activeBudgetsProvider);

              await ref.read(
                activeBudgetsProvider.future,
              );
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                20,
                20,
                20,
                120,
              ),
              itemCount: items.length,
              separatorBuilder: (_, __) =>
              const SizedBox(height: 14),
              itemBuilder: (context, index) {
                return _BudgetCard(
                  budget: items[index],
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _showBudgetSheet(
      BuildContext context, {
        Budget? budget,
      }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return _BudgetFormSheet(
          budget: budget,
        );
      },
    );
  }
}

class _BudgetCard extends ConsumerWidget {
  final Budget budget;

  const _BudgetCard({
    required this.budget,
  });

  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {
    final colorScheme = Theme.of(context).colorScheme;

    final spentAsync = ref.watch(
      budgetSpentProvider(
        BudgetSpentParams(
          categoryId: budget.categoryId,
          start: budget.startDate,
          end: budget.endDate,
        ),
      ),
    );

    return FutureBuilder<Category?>(
      future: ref
          .read(categoryDaoProvider)
          .getCategoryById(budget.categoryId),
      builder: (context, categorySnapshot) {
        final categoryName =
            categorySnapshot.data?.name ?? 'Unknown category';

        return Material(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              _showBudgetActions(
                context,
                ref,
                budget,
                categoryName,
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          categoryName,
                          maxLines: 1,
                          overflow:
                          TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _PeriodBadge(
                        budget: budget,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _formatDateRange(budget),
                    style: TextStyle(
                      fontSize: 12,
                      color:
                      colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  spentAsync.when(
                    loading: () => const _BudgetLoading(),
                    error: (_, __) =>
                    const Text(
                      'Unable to calculate spending.',
                    ),
                    data: (spent) {
                      return _BudgetProgress(
                        budget: budget,
                        spent: spent,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatDateRange(Budget budget) {
    final start = budget.startDate;
    final end = budget.endDate.subtract(
      const Duration(days: 1),
    );

    if (start.year == end.year &&
        start.month == end.month &&
        start.day == end.day) {
      return DateFormat(
        'MMM d, yyyy',
      ).format(start);
    }

    return '${DateFormat('MMM d').format(start)}'
        ' – '
        '${DateFormat('MMM d, yyyy').format(end)}';
  }

  void _showBudgetActions(
      BuildContext context,
      WidgetRef ref,
      Budget budget,
      String categoryName,
      ) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  categoryName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Budget options',
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.edit_outlined,
                ),
                title: const Text('Edit budget'),
                onTap: () {
                  Navigator.pop(sheetContext);

                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    backgroundColor:
                    Colors.transparent,
                    builder: (_) {
                      return _BudgetFormSheet(
                        budget: budget,
                      );
                    },
                  );
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: Theme.of(context)
                      .colorScheme
                      .error,
                ),
                title: const Text(
                  'Delete budget',
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);

                  final confirmed =
                  await _confirmDelete(
                    context,
                  );

                  if (!confirmed) {
                    return;
                  }

                  await ref
                      .read(
                    budgetControllerProvider,
                  )
                      .deleteBudget(
                    budget.id,
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _confirmDelete(
      BuildContext context,
      ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Delete budget?',
          ),
          content: const Text(
            'The budget will be permanently removed.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }
}

class _BudgetProgress extends StatelessWidget {
  final Budget budget;
  final int spent;

  const _BudgetProgress({
    required this.budget,
    required this.spent,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final limit = budget.amountMinor;

    final progress = limit <= 0
        ? 0.0
        : spent / limit;

    final isOver = spent > limit;

    final remaining = limit - spent;

    final progressValue =
    progress.clamp(0.0, 1.0);

    final progressColor = isOver
        ? colorScheme.error
        : colorScheme.primary;

    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment:
          CrossAxisAlignment.end,
          children: [
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: DefaultTextStyle.of(
                    context,
                  ).style,
                  children: [
                    TextSpan(
                      text: _formatAmount(spent),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight:
                        FontWeight.w700,
                      ),
                    ),
                    TextSpan(
                      text:
                      ' / ${_formatAmount(limit)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme
                            .onSurfaceVariant,
                        fontWeight:
                        FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${(progress * 100).toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: progressColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius:
          BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: progressValue,
            minHeight: 8,
            backgroundColor:
            colorScheme.outline
                .withOpacity(0.10),
            color: progressColor,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(
              isOver
                  ? Icons.warning_amber_rounded
                  : Icons.account_balance_wallet_outlined,
              size: 15,
              color: isOver
                  ? colorScheme.error
                  : colorScheme
                  .onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                isOver
                    ? '${_formatAmount(
                  spent - limit,
                )} over budget'
                    : '${_formatAmount(
                  remaining,
                )} remaining',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isOver
                      ? colorScheme.error
                      : colorScheme
                      .onSurfaceVariant,
                ),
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

class _PeriodBadge extends StatelessWidget {
  final Budget budget;

  const _PeriodBadge({
    required this.budget,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final label = switch (budget.periodType) {
      'weekly' => 'Weekly',
      'monthly' => 'Monthly',
      'yearly' => 'Yearly',
      'custom' => 'Custom',
      _ => budget.periodType,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: colorScheme.primary
            .withOpacity(0.08),
        borderRadius:
        BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: colorScheme.primary,
        ),
      ),
    );
  }
}

class _BudgetLoading extends StatelessWidget {
  const _BudgetLoading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 70,
      child: Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
        ),
      ),
    );
  }
}

class _EmptyBudgets extends StatelessWidget {
  const _EmptyBudgets();

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 48,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 14),
            Text(
              'No budgets yet',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Create a budget to keep track of your spending.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetFormSheet extends ConsumerStatefulWidget {
  final Budget? budget;

  const _BudgetFormSheet({
    this.budget,
  });

  @override
  ConsumerState<_BudgetFormSheet> createState() =>
      _BudgetFormSheetState();
}

class _BudgetFormSheetState
    extends ConsumerState<_BudgetFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _amountController;

  int? _categoryId;

  BudgetPeriod _period =
      BudgetPeriod.monthly;

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();

  bool _saving = false;

  bool get _isEditing =>
      widget.budget != null;

  @override
  void initState() {
    super.initState();

    final budget = widget.budget;

    _amountController = TextEditingController(
      text: budget == null
          ? ''
          : (budget.amountMinor / 100)
          .toStringAsFixed(2),
    );

    if (budget != null) {
      _categoryId = budget.categoryId;

      _period = switch (budget.periodType) {
        'weekly' => BudgetPeriod.weekly,
        'yearly' => BudgetPeriod.yearly,
        'custom' => BudgetPeriod.custom,
        _ => BudgetPeriod.monthly,
      };

      _startDate = budget.startDate;

      _endDate = budget.endDate.subtract(
        const Duration(days: 1),
      );
    } else {
      _setPeriodDates(
        BudgetPeriod.monthly,
      );
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _setPeriodDates(
      BudgetPeriod period,
      ) {
    final now = DateTime.now();

    switch (period) {
      case BudgetPeriod.weekly:
        final dayStart = DateTime(
          now.year,
          now.month,
          now.day,
        );

        final mondayOffset =
            dayStart.weekday - DateTime.monday;

        _startDate = dayStart.subtract(
          Duration(days: mondayOffset),
        );

        _endDate = _startDate.add(
          const Duration(days: 6),
        );
        break;

      case BudgetPeriod.monthly:
        _startDate = DateTime(
          now.year,
          now.month,
          1,
        );

        _endDate = DateTime(
          now.year,
          now.month + 1,
          0,
        );
        break;

      case BudgetPeriod.yearly:
        _startDate = DateTime(
          now.year,
          1,
          1,
        );

        _endDate = DateTime(
          now.year,
          12,
          31,
        );
        break;

      case BudgetPeriod.custom:
        _startDate = now;
        _endDate = now;
        break;
    }
  }

  void _onPeriodChanged(
      BudgetPeriod? value,
      ) {
    if (value == null) {
      return;
    }

    setState(() {
      _period = value;

      if (value != BudgetPeriod.custom) {
        _setPeriodDates(value);
      }
    });
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Select start date',
    );

    if (picked == null) {
      return;
    }

    setState(() {
      _startDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
      );

      if (_endDate.isBefore(_startDate)) {
        _endDate = _startDate;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate.isBefore(_startDate)
          ? _startDate
          : _endDate,
      firstDate: _startDate,
      lastDate: DateTime.now(),
      helpText: 'Select end date',
    );

    if (picked == null) {
      return;
    }

    setState(() {
      _endDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_categoryId == null) {
      _showError(
        'Please select a category.',
      );
      return;
    }

    final amountText =
    _amountController.text.trim();

    final amount = double.tryParse(
      amountText,
    );

    if (amount == null || amount <= 0) {
      _showError(
        'Enter a valid budget amount.',
      );
      return;
    }

    final amountMinor =
    (amount * 100).round();

    if (_endDate.isBefore(_startDate)) {
      _showError(
        'End date cannot be before start date.',
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final now = DateTime.now();

      final companion = BudgetsCompanion(
        id: widget.budget == null
            ? const drift.Value.absent()
            : drift.Value(widget.budget!.id),
        categoryId: drift.Value(_categoryId!),
        amountMinor: drift.Value(amountMinor),
        periodType: drift.Value(
          _period.name,
        ),
        startDate: drift.Value(_startDate),
        endDate: drift.Value(
          _endDate.add(
            const Duration(days: 1),
          ),
        ),
        isActive: const drift.Value(true),
        createdAt: drift.Value(
          widget.budget?.createdAt ?? now,
        ),
        updatedAt: drift.Value(now),
      );

      final controller = ref.read(
        budgetControllerProvider,
      );

      if (_isEditing) {
        await controller.updateBudget(
          companion,
        );
      } else {
        await controller.addBudget(
          companion,
        );
      }

      if (!mounted) {
        return;
      }

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) {
        return;
      }

      _showError(
        'Unable to save budget.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final categories =
    ref.watch(expenseCategoriesProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context)
            .viewInsets
            .bottom +
            20,
      ),
      child: Material(
        color: colorScheme.surface,
        borderRadius:
        BorderRadius.circular(28),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              8,
              20,
              8,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme
                            .onSurface
                            .withOpacity(0.15),
                        borderRadius:
                        BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    _isEditing
                        ? 'Edit budget'
                        : 'Add budget',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(
                      fontWeight:
                      FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 20),

                  categories.when(
                    loading: () =>
                    const LinearProgressIndicator(),
                    error: (_, __) => Text(
                      'Unable to load categories.',
                      style: TextStyle(
                        color:
                        colorScheme.error,
                      ),
                    ),
                    data: (items) {
                      return DropdownButtonFormField<int>(
                        initialValue: _categoryId,
                        decoration:
                        const InputDecoration(
                          labelText: 'Category',
                          prefixIcon: Icon(
                            Icons.category_outlined,
                          ),
                        ),
                        items: [
                          for (final category
                          in items)
                            DropdownMenuItem<int>(
                              value: category.id,
                              child: Text(
                                category.name,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _categoryId = value;
                          });
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Select a category';
                          }

                          return null;
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  TextFormField(
                    controller:
                    _amountController,
                    keyboardType:
                    const TextInputType
                        .numberWithOptions(
                      decimal: true,
                    ),
                    decoration:
                    const InputDecoration(
                      labelText: 'Budget amount',
                      prefixText: 'NPR ',
                      prefixIcon: Icon(
                        Icons.payments_outlined,
                      ),
                    ),
                    validator: (value) {
                      final amount =
                      double.tryParse(
                        value?.trim() ?? '',
                      );

                      if (amount == null ||
                          amount <= 0) {
                        return 'Enter a valid amount';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  DropdownButtonFormField<BudgetPeriod>(
                    initialValue: _period,
                    decoration:
                    const InputDecoration(
                      labelText: 'Period',
                      prefixIcon: Icon(
                        Icons.calendar_today_outlined,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value:
                        BudgetPeriod.weekly,
                        child: Text('Weekly'),
                      ),
                      DropdownMenuItem(
                        value:
                        BudgetPeriod.monthly,
                        child: Text('Monthly'),
                      ),
                      DropdownMenuItem(
                        value:
                        BudgetPeriod.yearly,
                        child: Text('Yearly'),
                      ),
                      DropdownMenuItem(
                        value:
                        BudgetPeriod.custom,
                        child: Text('Custom'),
                      ),
                    ],
                    onChanged:
                    _onPeriodChanged,
                  ),

                  const SizedBox(height: 16),

                  if (_period ==
                      BudgetPeriod.custom) ...[
                    _DateField(
                      label: 'Start date',
                      date: _startDate,
                      onTap: _pickStartDate,
                    ),
                    const SizedBox(height: 12),
                    _DateField(
                      label: 'End date',
                      date: _endDate,
                      onTap: _pickEndDate,
                    ),
                  ] else ...[
                    Container(
                      width: double.infinity,
                      padding:
                      const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colorScheme
                            .surfaceContainerLow,
                        borderRadius:
                        BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.date_range_outlined,
                            size: 20,
                            color: colorScheme
                                .onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                              children: [
                                Text(
                                  'Budget period',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(
                                  height: 3,
                                ),
                                Text(
                                  _formatFormDateRange(),
                                  style:
                                  const TextStyle(
                                    fontWeight:
                                    FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed:
                      _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                        width: 20,
                        height: 20,
                        child:
                        CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                          : Text(
                        _isEditing
                            ? 'Save changes'
                            : 'Create budget',
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatFormDateRange() {
    return '${DateFormat('MMM d, yyyy').format(_startDate)}'
        ' – '
        '${DateFormat('MMM d, yyyy').format(_endDate)}';
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final DateTime date;
  final VoidCallback onTap;

  const _DateField({
    required this.label,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius:
      BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(
            Icons.calendar_today_outlined,
          ),
        ),
        child: Text(
          DateFormat(
            'MMM d, yyyy',
          ).format(date),
        ),
      ),
    );
  }
}