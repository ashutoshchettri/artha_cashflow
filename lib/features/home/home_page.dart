import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/app_app_bar.dart';
import '../../providers/home_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/category_filter_provider.dart';
import '../settings/category_page.dart';
import 'widgets/add_transaction_sheet.dart';
import 'widgets/category_filter_sheet.dart';
import 'widgets/date_filter_strip.dart';
import 'widgets/overview_card.dart';
import 'widgets/recent_transactions_section.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with AutomaticKeepAliveClientMixin {
  DateFilterOption _selectedFilter = DateFilterOption.today;
  DateTimeRange? _customDateRange;
  int? categoryFilter;
  List<Category> categories = const <Category>[];

  void _onCategorySelected(int? categoryId) {
    categoryFilter = categoryId;
    ref.read(homeCategoryFilterProvider.notifier).state = categoryId;
    ref.invalidate(homeOverviewProvider(_getDateRange()));
  }

  @override
  bool get wantKeepAlive => true;

  HomeDateRange _getDateRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (_selectedFilter) {
      case DateFilterOption.today:
        return HomeDateRange(
          start: today,
          end: today.add(const Duration(days: 1)),
        );
      case DateFilterOption.yesterday:
        final yesterday = today.subtract(const Duration(days: 1));
        return HomeDateRange(start: yesterday, end: today);
      case DateFilterOption.last7Days:
        return HomeDateRange(
          start: today.subtract(const Duration(days: 6)),
          end: today.add(const Duration(days: 1)),
        );
      case DateFilterOption.last15Days:
        return HomeDateRange(
          start: today.subtract(const Duration(days: 14)),
          end: today.add(const Duration(days: 1)),
        );
      case DateFilterOption.last30Days:
        return HomeDateRange(
          start: today.subtract(const Duration(days: 29)),
          end: today.add(const Duration(days: 1)),
        );
      case DateFilterOption.currentMonth:
        return HomeDateRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 1),
        );
      case DateFilterOption.all:
        return HomeDateRange(
          start: DateTime(2000),
          end: DateTime.now().add(const Duration(days: 3650)),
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
          ).add(const Duration(days: 1));
          return HomeDateRange(start: start, end: end);
        }
        return HomeDateRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 1),
        );
    }
  }

  String _getSelectedFilterLabel() {
    switch (_selectedFilter) {
      case DateFilterOption.today:
        return 'Today';
      case DateFilterOption.yesterday:
        return 'Yesterday';
      case DateFilterOption.last7Days:
        return '7 Days';
      case DateFilterOption.last15Days:
        return '15 Days';
      case DateFilterOption.last30Days:
        return '30 Days';
      case DateFilterOption.currentMonth:
        return DateFormat('MMMM yyyy').format(DateTime.now());
      case DateFilterOption.all:
        return 'All';
      case DateFilterOption.custom:
        if (_customDateRange == null) return 'Custom';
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
    if (pickedStart == null || !mounted) return;

    final pickedEnd = await showDatePicker(
      context: context,
      initialDate: _customDateRange?.end ?? pickedStart,
      firstDate: pickedStart,
      lastDate: now,
      helpText: 'Select end date',
    );
    if (pickedEnd == null || !mounted) return;

    setState(() {
      _customDateRange = DateTimeRange(
        start: DateTime(pickedStart.year, pickedStart.month, pickedStart.day),
        end: DateTime(pickedEnd.year, pickedEnd.month, pickedEnd.day),
      );
      _selectedFilter = DateFilterOption.custom;
    });

    ref.invalidate(homeOverviewProvider(_getDateRange()));
  }

  void _selectFilter(DateFilterOption filter) {
    if (filter == DateFilterOption.custom) {
      _selectCustomRange();
      return;
    }
    setState(() => _selectedFilter = filter);
    ref.invalidate(homeOverviewProvider(_getDateRange()));
  }

  Future<void> _refresh() async {
    final range = _getDateRange();
    ref.invalidate(homeOverviewProvider(range));
    await ref.read(homeOverviewProvider(range).future);
  }

  Future<void> _showAddTransactionSheet() async {
    await showAddTransactionSheet(context);
  }

  Future<void> _showCategoryFilterSheet() async {
    await showCategoryFilterSheet(
      context: context,
      ref: ref,
      selectedCategoryId: categoryFilter,
      onCategorySelected: _onCategorySelected,
      categories: categories,
      title: 'Filter by category',
    );
  }

  Widget _addTransactionAction() {
    return IconButton(
      icon: const Icon(Icons.add_rounded),
      tooltip: 'Add transaction',
      onPressed: _showAddTransactionSheet,
    );
  }

  Widget _categoryFilterAction() {
    return IconButton(
      icon: const Icon(Icons.tune_rounded),
      tooltip: 'Filter by category',
      onPressed: _showCategoryFilterSheet,
    );
  }

  AsyncValue<HomeOverview> _applyCategoryFilter(
    AsyncValue<HomeOverview> overview,
    int? categoryId,
    List<Category> categories,
  ) {
    if (categoryId == null) return overview;

    return overview.whenData((HomeOverview data) {
      final filtered = data.transactions
          .where((Transaction t) => t.categoryId == categoryId)
          .toList();

      int expense = 0;
      int income = 0;
      for (final Transaction t in filtered) {
        if (t.type == 'expense') {
          expense += t.amountMinor.abs();
        } else if (t.type != 'transfer') {
          income += t.amountMinor.abs();
        }
      }

      return HomeOverview(
        expense: expense,
        income: income,
        net: income - expense,
        transactions: filtered,
      );
    });
  }

  String _getFilterLabel(
    String dateLabel,
    int? categoryId,
    List<Category> categories,
  ) {
    if (categoryId == null) return dateLabel;
    final category = categories.where((c) => c.id == categoryId).firstOrNull;
    final categoryName = category?.name ?? 'Category';
    return '$dateLabel · $categoryName';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final range = _getDateRange();
    final overview = ref.watch(homeOverviewProvider(range));
    final categoryFilterFromProvider = ref.watch(homeCategoryFilterProvider);
    if (categoryFilter == null) categoryFilter = categoryFilterFromProvider;
    final categoriesFromProvider =
        ref.watch(activeCategoriesProvider).asData?.value ?? const <Category>[];
    if (categories.isEmpty) categories = categoriesFromProvider;
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    final filtered = _applyCategoryFilter(
      overview,
      categoryFilter,
      categories,
    );
    final filterLabel = _getFilterLabel(
      _getSelectedFilterLabel(),
      categoryFilter,
      categories,
    );

    return Scaffold(
      appBar: AppAppBar(
        title: 'Ledger',
        actions: [_addTransactionAction(), _categoryFilterAction()],
        subtitle: categoryFilter != null
            ? 'Filtered to ${categories.where((c) => c.id == categoryFilter).firstOrNull?.name ?? 'category'}'
            : null,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          color: scheme.primary,
          backgroundColor: scheme.surfaceContainerHigh,
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: DateFilterStrip(
                    selectedFilter: _selectedFilter,
                    onFilterChanged: _selectFilter,
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  bottomNavClearance(context),
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    OverviewCard(
                      overview: filtered,
                      filterLabel: filterLabel,
                    ),
                    const SizedBox(height: 28),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'Recent activity',
                        style: m3e.typography.emphasized.titleSmall.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    RecentTransactionsSection(transactions: filtered),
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