import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/calendar/nepali_date.dart';
import '../../../core/currency/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_app_bar.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/insights_provider.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final surface = isDark ? scheme.surface : AppColors.neutral;
    final card = isDark ? scheme.surfaceContainerHigh : Colors.white;
    final border = isDark
        ? scheme.outlineVariant.withValues(alpha: 0.4)
        : const Color(0xFFE2E8F0);
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final primary = scheme.primary;
    final error = scheme.error;
    final track = isDark ? Colors.white10 : const Color(0xFFF1F5F9);

    final currency = ref.watch(selectedCurrencyProvider);

    final month = _selectedMonth;
    final currentRange = _currentRange;
    final previousRange = _previousRange;

    final income = ref.watch(monthlyIncomeProvider(currentRange));
    final expenses = ref.watch(monthlyExpenseProvider(currentRange));

    final previousIncome = ref.watch(monthlyIncomeProvider(previousRange));
    final previousExpenses = ref.watch(monthlyExpenseProvider(previousRange));

    final expenseBreakdown =
    ref.watch(expensesByCategoryProvider(currentRange));
    final categories = ref.watch(expenseCategoriesProvider);

    final hasError = [
      income,
      expenses,
      previousIncome,
      previousExpenses,
      expenseBreakdown,
      categories,
    ].any((value) => value.hasError);

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final navBarSpace = bottomInset + 58 + 20 + 24;

    if (hasError) {
      return Scaffold(
        backgroundColor: surface,
        appBar: const AppAppBar(title: 'Insights'),
        body: SafeArea(
          top: false,
          bottom: false,
          child: _ErrorState(
            onRetry: () {
              ref.invalidate(monthlyIncomeProvider);
              ref.invalidate(monthlyExpenseProvider);
              ref.invalidate(monthlyNetProvider);
              ref.invalidate(expensesByCategoryProvider);
              ref.invalidate(insightsTransactionsProvider);
            },
            ink: ink,
            muted: muted,
            error: error,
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

    if (currentIncome == null ||
        currentExpenses == null ||
        oldIncome == null ||
        oldExpenses == null ||
        breakdown == null ||
        categoryList == null) {
      return Scaffold(
        backgroundColor: surface,
        appBar: const AppAppBar(title: 'Insights'),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: CircularProgressIndicator(color: primary),
          ),
        ),
      );
    }

    final categoryNames = {
      for (final category in categoryList) category.id: category,
    };

    final chartEntries = breakdown.entries
        .where((entry) => entry.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final categoryColors = _chartColors(scheme);
    final totalExpenses = currentExpenses;
    final totalIncome = currentIncome;

    return Scaffold(
      backgroundColor: surface,
      appBar: const AppAppBar(title: 'Insights'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          color: primary,
          backgroundColor: card,
          onRefresh: () async {
            ref.invalidate(monthlyIncomeProvider);
            ref.invalidate(monthlyExpenseProvider);
            ref.invalidate(monthlyNetProvider);
            ref.invalidate(expensesByCategoryProvider);
            ref.invalidate(insightsTransactionsProvider);
            ref.invalidate(expenseTransactionsForRangeProvider);
            ref.invalidate(incomeTransactionsForRangeProvider);
          },
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, 16, 20, navBarSpace),
            children: [
              const SizedBox(height: 8),

              _monthSelector(
                month: month,
                card: card,
                border: border,
                ink: ink,
                muted: muted,
                primary: primary,
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      title: 'Income',
                      amount: totalIncome,
                      currency: currency,
                      icon: Icons.south_west_rounded,
                      color: primary,
                      card: card,
                      ink: ink,
                      muted: muted,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryCard(
                      title: 'Expenses',
                      amount: totalExpenses,
                      currency: currency,
                      icon: Icons.north_east_rounded,
                      color: error,
                      card: card,
                      ink: ink,
                      muted: muted,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              _SectionHeading(
                title: 'Income vs. expenses',
                subtitle: 'Compared with last month',
                ink: ink,
                muted: muted,
              ),
              const SizedBox(height: 12),
              _ChartCard(
                card: card,
                isDark: isDark,
                child: Column(
                  children: [
                    SizedBox(
                      height: 220,
                      child: _MonthlyBarChart(
                        currentIncome: totalIncome,
                        currentExpenses: totalExpenses,
                        previousIncome: oldIncome,
                        previousExpenses: oldExpenses,
                        currentLabel: _shortMonth(month),
                        previousLabel:
                        _shortMonth(DateTime(month.year, month.month - 1)),
                        currency: currency,
                        primary: primary,
                        error: error,
                        muted: muted,
                        border: border,
                        tooltipBg: scheme.inverseSurface,
                        tooltipFg: scheme.onInverseSurface,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LegendDot(
                          label: 'Income',
                          color: primary,
                          ink: ink,
                        ),
                        const SizedBox(width: 20),
                        _LegendDot(
                          label: 'Expenses',
                          color: error,
                          ink: ink,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              _SectionHeading(
                title: 'Where your money goes',
                subtitle: 'Expense breakdown by category',
                ink: ink,
                muted: muted,
              ),
              const SizedBox(height: 12),
              _ChartCard(
                card: card,
                isDark: isDark,
                child: chartEntries.isEmpty
                    ? _EmptyChart(
                  message: 'No categorized expenses this month.',
                  muted: muted,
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
                            for (var i = 0;
                            i < chartEntries.length;
                            i++)
                              PieChartSectionData(
                                value:
                                chartEntries[i].value.toDouble(),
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
                    for (var i = 0;
                    i < chartEntries.length;
                    i++)
                      _CategoryBreakdownRow(
                        name: categoryNames[chartEntries[i].key]
                            ?.name ??
                            'Unknown',
                        amountMinor: chartEntries[i].value,
                        currency: currency,
                        totalMinor: chartEntries.fold<int>(
                          0,
                              (sum, entry) => sum + entry.value,
                        ),
                        color:
                        categoryColors[i % categoryColors.length],
                        muted: muted,
                        ink: ink,
                        track: track,
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              _SectionHeading(
                title: 'Monthly comparison',
                subtitle: 'How this month compares to last',
                ink: ink,
                muted: muted,
              ),
              const SizedBox(height: 12),
              _ChartCard(
                card: card,
                isDark: isDark,
                child: Column(
                  children: [
                    _ComparisonRow(
                      title: 'Income',
                      current: totalIncome,
                      previous: oldIncome,
                      currency: currency,
                      color: primary,
                      muted: muted,
                      ink: ink,
                      track: track,
                    ),
                    const SizedBox(height: 20),
                    _ComparisonRow(
                      title: 'Expenses',
                      current: totalExpenses,
                      previous: oldExpenses,
                      currency: currency,
                      color: error,
                      muted: muted,
                      ink: ink,
                      track: track,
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

  Widget _monthSelector({
    required DateTime month,
    required Color card,
    required Color border,
    required Color ink,
    required Color muted,
    required Color primary,
  }) {
    final isCurrentMonth = _monthOffset == 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: () => setState(() => _monthOffset--),
            icon: Icon(Icons.chevron_left_rounded, color: ink),
          ),
          Expanded(
            child: Column(
              children: [
                // When Bikram Sambat is the selected calendar the BS months
                // lead, with the Gregorian month shown as the secondary line.
                if (ref.watch(showBsDatesProvider)) ...[
                  Text(
                    bsMonthSpanLabel(month),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                  Text(
                    _fullMonth(month),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: ink.withValues(alpha: 0.7),
                    ),
                  ),
                ] else
                  Text(
                    _fullMonth(month),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                if (isCurrentMonth)
                  Text(
                    'Current month',
                    style: TextStyle(fontSize: 11, color: primary),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: isCurrentMonth
                ? null
                : () => setState(() => _monthOffset++),
            icon: Icon(
              Icons.chevron_right_rounded,
              color: isCurrentMonth
                  ? muted.withValues(alpha: 0.4)
                  : ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final int amount;
  final Currency currency;
  final IconData icon;
  final Color color;
  final Color card;
  final Color ink;
  final Color muted;
  final bool isDark;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.currency,
    required this.icon,
    required this.color,
    required this.card,
    required this.ink,
    required this.muted,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: isDark
            ? null
            : [
          BoxShadow(
            color: color.withValues(alpha: 0.045),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            _formatAmount(amount, currency),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              color: ink,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
              height: 1.15,
              fontFeatures: const [
                FontFeature.tabularFigures(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color ink;
  final Color muted;

  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.ink,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: ink,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(fontSize: 12, color: muted),
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  final Widget child;
  final Color card;
  final bool isDark;

  const _ChartCard({
    required this.child,
    required this.card,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? null
            : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _MonthlyBarChart extends StatelessWidget {
  final int currentIncome;
  final int currentExpenses;
  final int previousIncome;
  final int previousExpenses;
  final String currentLabel;
  final String previousLabel;
  final Currency currency;
  final Color primary;
  final Color error;
  final Color muted;
  final Color border;
  final Color tooltipBg;
  final Color tooltipFg;

  const _MonthlyBarChart({
    required this.currentIncome,
    required this.currentExpenses,
    required this.previousIncome,
    required this.previousExpenses,
    required this.currentLabel,
    required this.previousLabel,
    required this.currency,
    required this.primary,
    required this.error,
    required this.muted,
    required this.border,
    required this.tooltipBg,
    required this.tooltipFg,
  });

  @override
  Widget build(BuildContext context) {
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
          getDrawingHorizontalLine: (_) => FlLine(
            color: border,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => tooltipBg,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final label = rodIndex == 0 ? 'Income' : 'Expenses';
              return BarTooltipItem(
                '$label\n${_formatAmount((rod.toY * 100).round(), currency)}',
                TextStyle(
                  color: tooltipFg,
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
          _barGroup(0, previousIncome, previousExpenses),
          _barGroup(1, currentIncome, currentExpenses),
        ],
      ),
    );
  }

  BarChartGroupData _barGroup(int x, int income, int expenses) {
    return BarChartGroupData(
      x: x,
      barsSpace: 6,
      barRods: [
        BarChartRodData(
          toY: income / 100,
          width: 15,
          color: primary,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(5),
          ),
        ),
        BarChartRodData(
          toY: expenses / 100,
          width: 15,
          color: error,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(5),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;
  final Color color;
  final Color ink;

  const _LegendDot({
    required this.label,
    required this.color,
    required this.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: ink),
        ),
      ],
    );
  }
}

class _CategoryBreakdownRow extends StatelessWidget {
  final String name;
  final int amountMinor;
  final Currency currency;
  final int totalMinor;
  final Color color;
  final Color muted;
  final Color ink;
  final Color track;

  const _CategoryBreakdownRow({
    required this.name,
    required this.amountMinor,
    required this.currency,
    required this.totalMinor,
    required this.color,
    required this.muted,
    required this.ink,
    required this.track,
  });

  @override
  Widget build(BuildContext context) {
    final percentage =
    totalMinor > 0 ? amountMinor / totalMinor * 100 : 0.0;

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
                    color: ink,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: (percentage / 100).clamp(0.0, 1.0),
                    minHeight: 5,
                    backgroundColor: track,
                    color: color,
                  ),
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
                  color: ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: TextStyle(fontSize: 11, color: muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  final String title;
  final int current;
  final int previous;
  final Currency currency;
  final Color color;
  final Color muted;
  final Color ink;
  final Color track;

  const _ComparisonRow({
    required this.title,
    required this.current,
    required this.previous,
    required this.currency,
    required this.color,
    required this.muted,
    required this.ink,
    required this.track,
  });

  @override
  Widget build(BuildContext context) {
    final difference = current - previous;
    final percentage =
    previous > 0 ? difference.abs() / previous * 100 : null;

    final changeLabel = previous == 0
        ? (current == 0 ? 'No change' : 'New activity')
        : '${difference >= 0 ? '+' : '-'}${percentage!.toStringAsFixed(1)}%';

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
                  color: ink,
                ),
              ),
            ),
            Text(
              _formatAmount(current, currency),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: current == 0 && previous == 0
                ? 0
                : current / (current > previous ? current : previous),
            minHeight: 6,
            backgroundColor: track,
            color: color,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                'Previous: ${_formatAmount(previous, currency)}',
                style: TextStyle(fontSize: 11, color: muted),
              ),
            ),
            Text(
              changeLabel,
              style: TextStyle(fontSize: 11, color: muted),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyChart extends StatelessWidget {
  final String message;
  final Color muted;

  const _EmptyChart({required this.message, required this.muted});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 180,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.pie_chart_outline_rounded,
              size: 42,
              color: muted,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  final Color ink;
  final Color muted;
  final Color error;

  const _ErrorState({
    required this.onRetry,
    required this.ink,
    required this.muted,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 42, color: error),
            const SizedBox(height: 12),
            Text(
              'Unable to load insights',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please try again.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

List<Color> _chartColors(ColorScheme colors) => [
  colors.primary,
  colors.secondary,
  colors.tertiary,
  colors.primaryContainer,
  colors.secondaryContainer,
  colors.tertiaryContainer,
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

  final decimalPart =
  decimals == 0 ? '' : '.${decimals.toString().padLeft(2, '0')}';

  return '${moneySymbol(currency)}${buffer.toString()}$decimalPart';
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