import 'package:fl_chart/fl_chart.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/calendar/nepali_date.dart';
import '../../../core/currency/currency.dart';
import '../../../core/database/app_database.dart';
import '../../../core/widgets/app_app_bar.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/category_filter_provider.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/insights_provider.dart';
import '../settings/category_page.dart';
import '../settings/widgets/expressive_bits.dart';
import '../home/widgets/category_filter_sheet.dart';

class InsightsPage extends ConsumerStatefulWidget {
  const InsightsPage({super.key});

  @override
  ConsumerState<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends ConsumerState<InsightsPage> {
  int _monthOffset = 0;
  int? _lastIncome;
  int? _lastExpenses;
  int? _lastPreviousIncome;
  int? _lastPreviousExpenses;
  int? _categoryFilter;
  List<Category> _activeCategories = const <Category>[];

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

  void _onCategorySelected(int? categoryId) {
    _categoryFilter = categoryId;
    ref.read(insightsCategoryFilterProvider.notifier).state = categoryId;
    _invalidateAll(ref);
  }

  Widget _breakdownContent({
    required List<MapEntry<int, int>> chartEntries,
    required Map<int, Category> categoryNames,
    required List<Color> categoryColors,
    required int totalBreakdown,
    required Currency currency,
    required ColorScheme scheme,
    required ThemeData theme,
    required List<Category> activeCategories,
    required int? categoryFilter,
  }) {
    if (categoryFilter != null) {
      // Focused single-category view.
      final entry = chartEntries
          .where((e) => e.key == categoryFilter)
          .firstOrNull;
      final category = categoryNames[categoryFilter] ??
          activeCategories.where((c) => c.id == categoryFilter).firstOrNull;

      final categoryAmount = entry?.value ?? 0;

      final emoji = category?.icon?.trim();

      return Column(
        children: [
          SizedBox(
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.surfaceContainerHighest,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (emoji != null && emoji.isNotEmpty)
                          ScallopBadge(
                            emoji: emoji,
                            accent: category?.color != null
                                ? _parseColor(category!.color!)
                                : scheme.primary,
                            size: 72,
                          )
                        else
                          ScallopBadge(
                            icon: Icons.category_outlined,
                            accent: scheme.primary,
                            size: 72,
                          ),
                        const SizedBox(height: 8),
                        Text(
                          _formatAmount(categoryAmount, currency),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _CategoryBreakdownRow(
            name: category?.name ?? 'Unknown',
            amountMinor: categoryAmount,
            currency: currency,
            totalMinor: totalBreakdown,
            color: category?.color != null
                ? _parseColor(category!.color!)
                : categoryColors[0],
            isLast: true,
          ),
        ],
      );
    }

    // Full breakdown with pie chart.
    if (chartEntries.isEmpty) {
      return const _EmptyChart(
        message: 'No categorized expenses this month.',
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 4,
                  centerSpaceRadius: 66,
                  startDegreeOffset: -90,
                  sections: [
                    for (var i = 0; i < chartEntries.length; i++)
                      PieChartSectionData(
                        value: chartEntries[i].value.toDouble(),
                        color: categoryColors[
                            i % categoryColors.length],
                        radius: 30,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Total spent',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 110,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formatAmount(totalBreakdown, currency),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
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
            color: categoryColors[i % categoryColors.length],
            isLast: i == chartEntries.length - 1,
          ),
      ],
    );
  }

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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final currency = ref.watch(selectedCurrencyProvider);

    final month = _selectedMonth;
    final currentRange = _currentRange;
    final previousRange = _previousRange;

    final categoryFilterFromProvider =
        ref.watch(insightsCategoryFilterProvider);
    if (_categoryFilter == null) {
      _categoryFilter = categoryFilterFromProvider;
    }
    final activeCategoriesFromProvider =
        ref.watch(activeCategoriesProvider).asData?.value ?? const <Category>[];
    if (_activeCategories.isEmpty) {
      _activeCategories = activeCategoriesFromProvider;
    }
    final categoryFilter = _categoryFilter;
    final activeCategories = _activeCategories;

    final breakdownTitle = categoryFilter == null
        ? 'Where your money goes'
        : activeCategories
            .where((c) => c.id == categoryFilter)
            .firstOrNull
            ?.name ??
        'Category';
    final breakdownSubtitle = categoryFilter == null
        ? 'Expense breakdown by category'
        : 'Spending on this category this month';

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
          child: _ErrorState(onRetry: () => _invalidateAll(ref)),
        ),
      );
    }

    final currentIncome = income.asData?.value;
    final currentExpenses = expenses.asData?.value;
    final oldIncome = previousIncome.asData?.value;
    final oldExpenses = previousExpenses.asData?.value;
    final breakdown = expenseBreakdown.asData?.value;
    final categoryList = categories.asData?.value;

    if (currentIncome != null) _lastIncome = currentIncome;
    if (currentExpenses != null) _lastExpenses = currentExpenses;
    if (oldIncome != null) _lastPreviousIncome = oldIncome;
    if (oldExpenses != null) _lastPreviousExpenses = oldExpenses;

    final displayIncome = currentIncome ?? _lastIncome;
    final displayExpenses = currentExpenses ?? _lastExpenses;

    final categoryNames = {
      if (categoryList != null)
        for (final category in categoryList) category.id: category,
    };

    final chartEntries =
    (breakdown?.entries ?? <MapEntry<int, int>>[])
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
      appBar: AppAppBar(
        title: 'Insights',
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Filter by category',
            onPressed: () =>
                showCategoryFilterSheet(
                  context: context,
                  ref: ref,
                  selectedCategoryId: categoryFilter,
                  onCategorySelected: _onCategorySelected,
                  categories: activeCategories,
                  title: 'Filter expenses by category',
                ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          color: scheme.primary,
          backgroundColor: scheme.surfaceContainerHigh,
          onRefresh: () async => _invalidateAll(ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              20,
              8,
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
              const SizedBox(height: 14),

              _NetHero(
                income: displayIncome,
                expenses: displayExpenses,
                previousNet: previousNet,
                hasPrevious: _lastPreviousIncome != null &&
                    _lastPreviousExpenses != null,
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
                        _LegendDot(label: 'Income', color: scheme.primary),
                        const SizedBox(width: 20),
                        _LegendDot(label: 'Expenses', color: scheme.error),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              _ChartSection(
                title: breakdownTitle,
                subtitle: breakdownSubtitle,
                loading: anyLoading,
                child: _breakdownContent(
                  chartEntries: chartEntries,
                  categoryNames: categoryNames,
                  categoryColors: categoryColors,
                  totalBreakdown: totalBreakdown,
                  currency: currency,
                  scheme: scheme,
                  theme: theme,
                  activeCategories: activeCategories,
                  categoryFilter: categoryFilter,
                ),
              ),

              const SizedBox(height: 28),

              _ChartSection(
                title: 'Monthly comparison',
                subtitle: 'How this month compares to last',
                loading: anyLoading,
                panel: false,
                child: Column(
                  children: [
                    _ComparisonTile(
                      title: 'Income',
                      icon: Icons.south_west_rounded,
                      current: totalIncome,
                      previous: previousIncomeValue,
                      currency: currency,
                      color: scheme.primary,
                      higherIsBetter: true,
                      borderRadius: _groupRadius(0, 3),
                    ),
                    const SizedBox(height: 3),
                    _ComparisonTile(
                      title: 'Expenses',
                      icon: Icons.north_east_rounded,
                      current: totalExpenses,
                      previous: previousExpensesValue,
                      currency: currency,
                      color: scheme.error,
                      higherIsBetter: false,
                      borderRadius: _groupRadius(1, 3),
                    ),
                    const SizedBox(height: 3),
                    _ComparisonTile(
                      title: 'Net',
                      icon: Icons.account_balance_wallet_rounded,
                      current: net,
                      previous: previousNet,
                      currency: currency,
                      color: scheme.tertiary,
                      higherIsBetter: true,
                      signed: true,
                      borderRadius: _groupRadius(2, 3),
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

BorderRadius _groupRadius(int index, int count) {
  const outer = Radius.circular(28);
  const inner = Radius.circular(8);
  final isFirst = index == 0;
  final isLast = index == count - 1;

  return BorderRadius.only(
    topLeft: isFirst ? outer : inner,
    topRight: isFirst ? outer : inner,
    bottomLeft: isLast ? outer : inner,
    bottomRight: isLast ? outer : inner,
  );
}

// ─────────────────────────────────────────────────────────────────────────
// Month navigator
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

    final primaryLabel = showBs ? bsMonthSpanLabel(month) : _fullMonth(month);
    final secondaryLabel = showBs ? _fullMonth(month) : null;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            _NavArrow(
              icon: Icons.chevron_left_rounded,
              tooltip: 'Previous month',
              onPressed: loading ? null : onPrevious,
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (secondaryLabel != null)
                    Text(
                      secondaryLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      primaryLabel,
                      key: ValueKey(primaryLabel),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: m3e.typography.emphasized.titleMedium.copyWith(
                        color: scheme.onSurface,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  isCurrentMonth
                      ? Text(
                    'Current month',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                      : const SizedBox(height: 16),
                ],
              ),
            ),
            _NavArrow(
              icon: Icons.chevron_right_rounded,
              tooltip: 'Next month',
              onPressed: loading ? null : onNext,
              disabled: isCurrentMonth,
            ),
          ],
        ),
      ),
    );
  }
}

class _NavArrow extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool disabled;

  const _NavArrow({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return IconButton(
      tooltip: tooltip,
      onPressed: disabled ? null : onPressed,
      style: IconButton.styleFrom(
        foregroundColor: scheme.onSurface,
        disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.3),
        fixedSize: const Size(48, 48),
        shape: const CircleBorder(),
      ),
      icon: Icon(icon, size: 24),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Net hero
// ─────────────────────────────────────────────────────────────────────────

class _NetHero extends StatelessWidget {
  final int? income;
  final int? expenses;
  final int previousNet;
  final bool hasPrevious;
  final Currency currency;
  final bool loading;

  const _NetHero({
    required this.income,
    required this.expenses,
    required this.previousNet,
    required this.hasPrevious,
    required this.currency,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;

    final loaded = income != null && expenses != null;
    final net = loaded ? income! - expenses! : null;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.tertiaryContainer,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(36)),
      padding: const EdgeInsets.all(22),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: loading ? 0.65 : 1,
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
                        'Net cash flow',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: onContainer.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (net == null)
                        Text(
                          '…',
                          style: m3e.typography.emphasized.headlineMedium
                              .copyWith(color: onContainer, fontSize: 38),
                        )
                      else
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _formatSignedAmount(net, currency),
                            style: m3e.typography.emphasized.headlineMedium
                                .copyWith(
                              color: onContainer,
                              fontSize: 38,
                              letterSpacing: -1,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 80,
                  height: 80,
                  decoration: ShapeDecoration(
                    color: scheme.tertiary,
                    shape: kScallop,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    (net ?? 0) >= 0
                        ? Icons.trending_up_rounded
                        : Icons.trending_down_rounded,
                    size: 36,
                    color: scheme.onTertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _HeroTile(
                    label: 'Income',
                    icon: Icons.south_west_rounded,
                    badgeColor: scheme.primary,
                    onBadge: scheme.onPrimary,
                    amount: income == null
                        ? null
                        : _formatAmount(income!, currency),
                    textColor: onContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HeroTile(
                    label: 'Expenses',
                    icon: Icons.north_east_rounded,
                    badgeColor: scheme.error,
                    onBadge: scheme.onError,
                    amount: expenses == null
                        ? null
                        : _formatAmount(expenses!, currency),
                    textColor: onContainer,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color badgeColor;
  final Color onBadge;
  final String? amount;
  final Color textColor;

  const _HeroTile({
    required this.label,
    required this.icon,
    required this.badgeColor,
    required this.onBadge,
    required this.amount,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final m3e = M3ETheme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: textColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: ShapeDecoration(
                  color: badgeColor,
                  shape: kScallop,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 16, color: onBadge),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: m3e.typography.emphasized.labelMedium.copyWith(
                    color: textColor.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (amount == null)
            Text(
              '…',
              style: m3e.typography.emphasized.headlineSmall.copyWith(
                color: textColor,
              ),
            )
          else
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                amount!,
                maxLines: 1,
                style: m3e.typography.emphasized.headlineSmall.copyWith(
                  color: textColor,
                  fontSize: 22,
                  letterSpacing: -0.5,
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
// Chart section
// ─────────────────────────────────────────────────────────────────────────

class _ChartSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final bool loading;
  final bool panel;

  const _ChartSection({
    required this.title,
    required this.subtitle,
    required this.child,
    required this.loading,
    this.panel = true,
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
          child: panel
              ? Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(32),
            ),
            child: child,
          )
              : child,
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
    final border = scheme.outlineVariant.withValues(alpha: 0.4);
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
          getDrawingHorizontalLine: (_) => FlLine(
            color: border,
            strokeWidth: 1,
            dashArray: const [4, 6],
          ),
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
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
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
          width: 18,
          color: primary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
        ),
        BarChartRodData(
          toY: expenses / 100,
          width: 18,
          color: error,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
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
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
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
  final bool isLast;

  const _CategoryBreakdownRow({
    required this.name,
    required this.amountMinor,
    required this.currency,
    required this.totalMinor,
    required this.color,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percentage = totalMinor > 0 ? amountMinor / totalMinor * 100 : 0.0;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: ShapeDecoration(color: color, shape: kScallop),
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
                    fontSize: 14,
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
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Comparison tile
// ─────────────────────────────────────────────────────────────────────────

class _ComparisonTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final int current;
  final int previous;
  final Currency currency;
  final Color color;
  final bool higherIsBetter;
  final bool signed;
  final BorderRadius borderRadius;

  const _ComparisonTile({
    required this.title,
    required this.icon,
    required this.current,
    required this.previous,
    required this.currency,
    required this.color,
    required this.higherIsBetter,
    required this.borderRadius,
    this.signed = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final difference = current - previous;
    final percentage =
    previous != 0 ? difference.abs() / previous.abs() * 100 : null;

    final String deltaLabel;
    if (previous == 0) {
      deltaLabel = current == 0 ? 'No change' : 'New activity';
    } else if (difference == 0) {
      deltaLabel = 'No change';
    } else {
      deltaLabel =
      '${difference >= 0 ? '+' : '-'}${percentage!.toStringAsFixed(1)}%';
    }

    final _Delta delta;
    if (difference == 0 || previous == 0) {
      delta = _Delta.neutral;
    } else if ((difference > 0) == higherIsBetter) {
      delta = _Delta.good;
    } else {
      delta = _Delta.bad;
    }

    final displayCurrent = signed
        ? _formatSignedAmount(current, currency)
        : _formatAmount(current, currency);
    final displayPrevious = signed
        ? _formatSignedAmount(previous, currency)
        : _formatAmount(previous, currency);

    final denominator =
    current.abs() > previous.abs() ? current.abs() : previous.abs();
    final progress = denominator == 0 ? 0.0 : current.abs() / denominator;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScallopBadge(icon: icon, accent: color, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            displayCurrent,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  M3EProgressIndicator.linear(
                    value: progress.clamp(0.0, 1.0),
                    linearSize: M3EProgressIndicatorSize.s,
                    trackColor: scheme.surfaceContainerHighest,
                    color: color,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Previous: $displayPrevious',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _DeltaPill(
                        label: deltaLabel,
                        delta: delta,
                        up: difference >= 0,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Delta { good, bad, neutral }

class _DeltaPill extends StatelessWidget {
  final String label;
  final _Delta delta;
  final bool up;

  const _DeltaPill({
    required this.label,
    required this.delta,
    required this.up,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (bg, fg) = switch (delta) {
      _Delta.good => (scheme.primaryContainer, scheme.onPrimaryContainer),
      _Delta.bad => (scheme.errorContainer, scheme.onErrorContainer),
      _Delta.neutral => (
      scheme.surfaceContainerHighest,
      scheme.onSurfaceVariant,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (delta != _Delta.neutral) ...[
            Icon(
              up ? Icons.trending_up_rounded : Icons.trending_down_rounded,
              size: 13,
              color: fg,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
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
      height: 190,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScallopBadge(
              icon: Icons.pie_chart_outline_rounded,
              accent: scheme.primary,
              size: 72,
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
              size: 88,
            ),
            const SizedBox(height: 20),
            Text(
              'Unable to load insights',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please try again.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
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

Color _parseColor(String hex) {
  final buffer = StringBuffer();
  if (hex.length == 6 || hex.length == 7) buffer.write('ff');
  buffer.write(hex.replaceAll('#', ''));
  if (buffer.length < 8) {
    buffer.write('000000'.substring(buffer.length - 8));
  }
  return Color(int.parse(buffer.toString(), radix: 16));
}

List<Color> _chartColors(ColorScheme colors) {
  final base = HSLColor.fromColor(colors.primary);
  final isDark = colors.brightness == Brightness.dark;

  final lightness = isDark
      ? base.lightness.clamp(0.55, 0.75).toDouble()
      : base.lightness.clamp(0.35, 0.55).toDouble();
  final saturation = base.saturation.clamp(0.45, 0.85).toDouble();

  return [
    colors.primary,
    for (var i = 1; i < 8; i++)
      HSLColor.fromAHSL(
        1,
        (base.hue + i * 45) % 360,
        saturation,
        lightness,
      ).toColor(),
  ];
}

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