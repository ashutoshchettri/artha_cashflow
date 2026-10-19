import 'package:fl_chart/fl_chart.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/calendar/nepali_date.dart';
import '../../../core/currency/currency.dart';
import '../../../core/widgets/app_app_bar.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/insights_provider.dart';
import '../settings/category_page.dart';
import '../settings/widgets/expressive_bits.dart';

class InsightsPage extends ConsumerStatefulWidget {
  const InsightsPage({super.key});

  @override
  ConsumerState<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends ConsumerState<InsightsPage> {
  int _monthOffset = 0;

  DateTime get _selectedMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month + _monthOffset);
  }

  DateRange _rangeFor(DateTime month) {
    return DateRange(
      start: DateTime(month.year, month.month),
      end: DateTime(month.year, month.month + 1),
    );
  }

  DateRange get _currentRange => _rangeFor(_selectedMonth);

  DateRange get _previousRange =>
      _rangeFor(DateTime(_selectedMonth.year, _selectedMonth.month - 1));

  void _invalidateAll(WidgetRef ref) {
    ref.invalidate(monthlyIncomeProvider);
    ref.invalidate(monthlyExpenseProvider);
    ref.invalidate(monthlyNetProvider);
    ref.invalidate(expensesByCategoryProvider);
    ref.invalidate(insightsTransactionsProvider);
    ref.invalidate(expenseTransactionsForRangeProvider);
    ref.invalidate(incomeTransactionsForRangeProvider);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final currency = ref.watch(selectedCurrencyProvider);

    final month = _selectedMonth;
    final currentRange = _currentRange;
    final previousRange = _previousRange;

    final income = ref.watch(monthlyIncomeProvider(currentRange));
    final expenses = ref.watch(monthlyExpenseProvider(currentRange));
    final previousIncome = ref.watch(monthlyIncomeProvider(previousRange));
    final previousExpenses = ref.watch(monthlyExpenseProvider(previousRange));
    final expenseBreakdown = ref.watch(
      expensesByCategoryProvider(currentRange),
    );
    final categories = ref.watch(expenseCategoriesProvider);

    final anyLoading = [
      income,
      expenses,
      previousIncome,
      previousExpenses,
      expenseBreakdown,
      categories,
    ].any((value) => value.isLoading);

    final anyError = [
      income,
      expenses,
      previousIncome,
      previousExpenses,
      expenseBreakdown,
      categories,
    ].any((value) => value.hasError);

    if (anyError) {
      return Scaffold(
        backgroundColor: scheme.surface,
        appBar: const AppAppBar(title: 'Insights'),
        body: SafeArea(
          top: false,
          bottom: false,
          child: _ErrorState(
            onRetry: () => _invalidateAll(ref),
          ),
        ),
      );
    }

    final currentIncome = income.asData?.value;
    final currentExpenses = expenses.asData?.value;
    final oldIncome = previousIncome.asData?.value;
    final oldExpenses = previousExpenses.asData?.value;
    final breakdown = expenseBreakdown.asData?.value;
    final categoryList = categories.asData?.value;

    final categoryNames = {
      if (categoryList != null)
        for (final category in categoryList) category.id: category,
    };

    final chartEntries = (breakdown?.entries ?? <MapEntry<int, int>>[])
        .where((entry) => entry.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final totalIncome = currentIncome ?? 0;
    final totalExpenses = currentExpenses ?? 0;
    final previousIncomeValue = oldIncome ?? 0;
    final previousExpensesValue = oldExpenses ?? 0;
    final net = totalIncome - totalExpenses;
    final previousNet = previousIncomeValue - previousExpensesValue;

    final totalBreakdown = chartEntries.fold<int>(
      0,
          (sum, entry) => sum + entry.value,
    );

    final categoryColors = _chartColors(scheme);

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'Insights'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          color: scheme.primary,
          backgroundColor: scheme.surfaceContainerHigh,
          onRefresh: () async => _invalidateAll(ref),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              bottomNavClearance(context),
            ),
            children: [
              _MonthNavigator(
                month: month,
                isCurrentMonth: _monthOffset == 0,
                loading: anyLoading,
                onPrevious: () => setState(() => _monthOffset--),
                onNext: _monthOffset == 0
                    ? null
                    : () => setState(() => _monthOffset++),
              ),
              const SizedBox(height: 20),

              _TotalsStrip(
                income: currentIncome,
                expenses: currentExpenses,
                currency: currency,
                loading: anyLoading,
              ),
              const SizedBox(height: 28),

              _ChartSection(
                title: 'Income vs. expenses',
                subtitle: 'Compared with last month',
                loading: anyLoading,
                child: Column(
                  children: [
                    SizedBox(
                      height: 220,
                      child: _MonthlyBarChart(
                        currentIncome: totalIncome,
                        currentExpenses: totalExpenses,
                        previousIncome: previousIncomeValue,
                        previousExpenses: previousExpensesValue,
                        currentLabel: _shortMonth(month),
                        previousLabel: _shortMonth(
                          DateTime(month.year, month.month - 1),
                        ),
                        currency: currency,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LegendDot(
                          label: 'Income',
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 20),
                        _LegendDot(
                          label: 'Expenses',
                          color: scheme.error,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              _ChartSection(
                title: 'Where your money goes',
                subtitle: 'Expense breakdown by category',
                loading: anyLoading,
                child: chartEntries.isEmpty
                    ? const _EmptyChart(
                  message: 'No categorized expenses this month.',
                )
                    : Column(
                  children: [
                    SizedBox(
                      height: 210,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 56,
                          startDegreeOffset: -90,
                          sections: [
                            for (var i = 0; i < chartEntries.length; i++)
                              PieChartSectionData(
                                value: chartEntries[i].value.toDouble(),
                                color: categoryColors[
                                i % categoryColors.length],
                                radius: 26,
                                showTitle: false,
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    for (var i = 0; i < chartEntries.length; i++)
                      _CategoryBreakdownRow(
                        name: categoryNames[chartEntries[i].key]?.name ??
                            'Unknown',
                        amountMinor: chartEntries[i].value,
                        currency: currency,
                        totalMinor: totalBreakdown,
                        color:
                        categoryColors[i % categoryColors.length],
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              _ChartSection(
                title: 'Monthly comparison',
                subtitle: 'How this month compares to last',
                loading: anyLoading,
                child: Column(
                  children: [
                    _ComparisonRow(
                      title: 'Income',
                      current: totalIncome,
                      previous: previousIncomeValue,
                      currency: currency,
                      color: scheme.primary,
                    ),
                    const SizedBox(height: 20),
                    _ComparisonRow(
                      title: 'Expenses',
                      current: totalExpenses,
                      previous: previousExpensesValue,
                      currency: currency,
                      color: scheme.error,
                    ),
                    const SizedBox(height: 20),
                    _ComparisonRow(
                      title: 'Net',
                      current: net,
                      previous: previousNet,
                      currency: currency,
                      color: scheme.primary,
                      signed: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Month navigator — with in-place loading indicator
// ─────────────────────────────────────────────────────────────────────────

class _MonthNavigator extends ConsumerWidget {
  final DateTime month;
  final bool isCurrentMonth;
  final bool loading;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  const _MonthNavigator({
    required this.month,
    required this.isCurrentMonth,
    required this.loading,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final showBs = ref.watch(showBsDatesProvider);
    final onContainer = scheme.onPrimaryContainer;

    final primaryLabel = showBs ? bsMonthSpanLabel(month) : _fullMonth(month);
    final secondaryLabel = showBs ? _fullMonth(month) : null;

    return Column(
      children: [
        M3ECard(
          variant: M3ECardVariant.filled,
          color: scheme.primaryContainer,
          expanded: true,
          borderRadius: const BorderRadius.all(Radius.circular(36)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Row(
            children: [
              _NavArrow(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Previous month',
                onPressed: loading ? null : onPrevious,
                foreground: onContainer,
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (secondaryLabel != null) ...[
                      Text(
                        secondaryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: onContainer.withValues(alpha: 0.7),
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Text(
                        primaryLabel,
                        key: ValueKey(primaryLabel),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: m3e.typography.emphasized.titleLarge.copyWith(
                          color: onContainer,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (isCurrentMonth)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: onContainer.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Current month',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: onContainer,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 18),
                  ],
                ),
              ),
              _NavArrow(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Next month',
                onPressed: loading ? null : onNext,
                foreground: onContainer,
                disabled: isCurrentMonth,
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: loading
              ? ClipRRect(
            key: const ValueKey('loading'),
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 3,
              color: scheme.primary,
              backgroundColor:
              scheme.primary.withValues(alpha: 0.12),
            ),
          )
              : const SizedBox(
            key: ValueKey('idle'),
            height: 3,
          ),
        ),
      ],
    );
  }
}

class _NavArrow extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color foreground;
  final bool disabled;

  const _NavArrow({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.foreground,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: disabled ? null : onPressed,
      style: IconButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: foreground,
        disabledBackgroundColor: Colors.transparent,
        disabledForegroundColor: foreground.withValues(alpha: 0.4),
        fixedSize: const Size(44, 44),
        shape: const CircleBorder(),
        side: BorderSide.none,
      ),
      icon: Icon(icon, size: 22),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Totals strip
// ─────────────────────────────────────────────────────────────────────────

class _TotalsStrip extends StatelessWidget {
  final int? income;
  final int? expenses;
  final Currency currency;
  final bool loading;

  const _TotalsStrip({
    required this.income,
    required this.expenses,
    required this.currency,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: _TotalTile(
            label: 'Income',
            amount: income,
            currency: currency,
            icon: Icons.south_west_rounded,
            color: scheme.primary,
            loading: loading,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TotalTile(
            label: 'Expenses',
            amount: expenses,
            currency: currency,
            icon: Icons.north_east_rounded,
            color: scheme.error,
            loading: loading,
          ),
        ),
      ],
    );
  }
}

class _TotalTile extends StatelessWidget {
  final String label;
  final int? amount;
  final Currency currency;
  final IconData icon;
  final Color color;
  final bool loading;

  const _TotalTile({
    required this.label,
    required this.amount,
    required this.currency,
    required this.icon,
    required this.color,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ScallopBadge(icon: icon, accent: color, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount == null
                  ? '…'
                  : _formatAmount(amount!, currency),
              maxLines: 1,
              style: m3e.typography.emphasized.titleLarge.copyWith(
                color: scheme.onSurface,
                fontSize: 22,
                letterSpacing: -0.6,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Chart section (with loading overlay that doesn't unmount the child)
// ─────────────────────────────────────────────────────────────────────────

class _ChartSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final bool loading;

  const _ChartSection({
    required this.title,
    required this.subtitle,
    required this.child,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: m3e.typography.emphasized.titleSmall.copyWith(
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: loading ? 0.55 : 1,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(28),
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Bar chart
// ─────────────────────────────────────────────────────────────────────────

class _MonthlyBarChart extends StatelessWidget {
  final int currentIncome;
  final int currentExpenses;
  final int previousIncome;
  final int previousExpenses;
  final String currentLabel;
  final String previousLabel;
  final Currency currency;

  const _MonthlyBarChart({
    required this.currentIncome,
    required this.currentExpenses,
    required this.previousIncome,
    required this.previousExpenses,
    required this.currentLabel,
    required this.previousLabel,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final border = scheme.outlineVariant.withValues(alpha: 0.5);
    final muted = scheme.onSurfaceVariant;
    final primary = scheme.primary;
    final error = scheme.error;

    final values = [
      currentIncome / 100,
      currentExpenses / 100,
      previousIncome / 100,
      previousExpenses / 100,
    ];

    final maxValue = values.fold<double>(
      0,
          (maximum, value) => value > maximum ? value : maximum,
    );

    final maxY = maxValue <= 0 ? 100.0 : maxValue * 1.25;

    return BarChart(
      BarChartData(
        maxY: maxY,
        minY: 0,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => scheme.inverseSurface,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final label = rodIndex == 0 ? 'Income' : 'Expenses';
              return BarTooltipItem(
                '$label\n${_formatAmount((rod.toY * 100).round(), currency)}',
                TextStyle(
                  color: scheme.onInverseSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: maxY / 4,
              getTitlesWidget: (value, meta) => Text(
                _compactAmount(value),
                style: TextStyle(fontSize: 10, color: muted),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, meta) {
                final label = value.toInt() == 0
                    ? previousLabel
                    : value.toInt() == 1
                    ? currentLabel
                    : '';

                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          _barGroup(0, previousIncome, previousExpenses, primary, error),
          _barGroup(1, currentIncome, currentExpenses, primary, error),
        ],
      ),
    );
  }

  BarChartGroupData _barGroup(
      int x,
      int income,
      int expenses,
      Color primary,
      Color error,
      ) {
    return BarChartGroupData(
      x: x,
      barsSpace: 6,
      barRods: [
        BarChartRodData(
          toY: income / 100,
          width: 15,
          color: primary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
        ),
        BarChartRodData(
          toY: expenses / 100,
          width: 15,
          color: error,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Legend
// ─────────────────────────────────────────────────────────────────────────

class _LegendDot extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendDot({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(label, style: TextStyle(fontSize: 12, color: scheme.onSurface)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Category breakdown row
// ─────────────────────────────────────────────────────────────────────────

class _CategoryBreakdownRow extends StatelessWidget {
  final String name;
  final int amountMinor;
  final Currency currency;
  final int totalMinor;
  final Color color;

  const _CategoryBreakdownRow({
    required this.name,
    required this.amountMinor,
    required this.currency,
    required this.totalMinor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percentage = totalMinor > 0 ? amountMinor / totalMinor * 100 : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                M3EProgressIndicator.linear(
                  value: (percentage / 100).clamp(0.0, 1.0),
                  linearSize: M3EProgressIndicatorSize.s,
                  trackColor: scheme.surfaceContainerHighest,
                  color: color,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatAmount(amountMinor, currency),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Comparison row
// ─────────────────────────────────────────────────────────────────────────

class _ComparisonRow extends StatelessWidget {
  final String title;
  final int current;
  final int previous;
  final Currency currency;
  final Color color;
  final bool signed;

  const _ComparisonRow({
    required this.title,
    required this.current,
    required this.previous,
    required this.currency,
    required this.color,
    this.signed = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final difference = current - previous;
    final percentage = previous != 0 ? difference.abs() / previous * 100 : null;

    final deltaLabel = previous == 0
        ? (current == 0 ? 'No change' : 'New activity')
        : '${difference >= 0 ? '+' : '-'}${percentage!.toStringAsFixed(1)}%';

    final deltaColor =
    difference > 0 ? scheme.primary : scheme.onSurfaceVariant;

    final displayCurrent = signed
        ? _formatSignedAmount(current, currency)
        : _formatAmount(current, currency);
    final displayPrevious = signed
        ? _formatSignedAmount(previous, currency)
        : _formatAmount(previous, currency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ),
            Text(
              displayCurrent,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        M3EProgressIndicator.linear(
          value: current == 0 && previous == 0
              ? 0
              : current.abs() /
              (current.abs() > previous.abs()
                  ? current.abs()
                  : previous.abs()),
          linearSize: M3EProgressIndicatorSize.s,
          trackColor: scheme.surfaceContainerHighest,
          color: color,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                'Previous: $displayPrevious',
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            HeroPill(
              icon: difference >= 0
                  ? Icons.trending_up_rounded
                  : Icons.trending_down_rounded,
              label: deltaLabel,
              color: deltaColor,
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Empty + error
// ─────────────────────────────────────────────────────────────────────────

class _EmptyChart extends StatelessWidget {
  final String message;

  const _EmptyChart({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return SizedBox(
      height: 180,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScallopBadge(
              icon: Icons.pie_chart_outline_rounded,
              accent: scheme.onSurfaceVariant,
              size: 64,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: m3e.typography.emphasized.titleSmall.copyWith(
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Add a category to an expense to see the split here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScallopBadge(
              icon: Icons.error_outline_rounded,
              accent: scheme.error,
              size: 84,
            ),
            const SizedBox(height: 18),
            Text(
              'Unable to load insights',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please try again.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────

List<Color> _chartColors(ColorScheme colors) => [
  colors.primary,
  colors.secondary,
  colors.primary,
  colors.primaryContainer,
  colors.secondaryContainer,
  colors.primaryContainer,
  colors.inversePrimary,
  colors.surfaceTint,
];

String _fullMonth(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[date.month - 1]} ${date.year}';
}

String _shortMonth(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[date.month - 1];
}

String _formatAmount(int amountMinor, Currency currency) {
  final amount = amountMinor.abs();
  final whole = amount ~/ 100;
  final decimals = amount % 100;

  final digits = whole.toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(digits[i]);
  }

  final decimalPart = decimals == 0
      ? ''
      : '.${decimals.toString().padLeft(2, '0')}';

  return '${moneySymbol(currency)}${buffer.toString()}$decimalPart';
}

String _formatSignedAmount(int amountMinor, Currency currency) {
  if (amountMinor == 0) return _formatAmount(0, currency);
  final sign = amountMinor < 0 ? '-' : '+';
  return '$sign${_formatAmount(amountMinor.abs(), currency)}';
}

String _compactAmount(double amount) {
  if (amount >= 10000000) {
    return '${(amount / 10000000).toStringAsFixed(1)}Cr';
  }
  if (amount >= 100000) {
    return '${(amount / 100000).toStringAsFixed(1)}L';
  }
  if (amount >= 1000) {
    return '${(amount / 1000).toStringAsFixed(0)}k';
  }
  return amount.toStringAsFixed(0);
}