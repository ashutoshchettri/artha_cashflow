import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';

/// A date range used to key [homeOverviewProvider].
///
/// The [allFilter] singleton is stable so selecting the **All** filter always
/// resolves to the same provider identity, regardless of when the page is
/// rebuilt. Using `DateTime.now()`-based bounds for the **All** case would
/// produce a different key on every rebuild and cause infinite reload loops.
class HomeDateRange {
  /// Start of the range. `null` only when [all] is true (the values are
  /// never read in that case).
  final DateTime? start;

  /// End of the range (exclusive). `null` only when [all] is true.
  final DateTime? end;

  /// Whether this instance represents the unbounded **All** filter.
  final bool all;

  const HomeDateRange({
    this.start,
    this.end,
    this.all = false,
  });

  /// Stable singleton used when the **All** filter is selected.
  ///
  /// Its [start]/[end] values are `null` and never read when [all] is true.
  static const allFilter = HomeDateRange(all: true);

  @override
  bool operator ==(Object other) {
    return other is HomeDateRange &&
        other.all == all &&
        (!all || (other.start == start && other.end == end));
  }

  @override
  int get hashCode =>
      all ? Object.hash(all, all) : Object.hash(start, end, all);
}

class HomeOverview {
  final int expense;
  final int income;
  final int net;
  final List<Transaction> transactions;

  const HomeOverview({
    required this.expense,
    required this.income,
    required this.net,
    required this.transactions,
  });
}

final homeOverviewProvider = FutureProvider.autoDispose.family<
    HomeOverview, HomeDateRange>((ref, range) async {
  final dao = ref.watch(transactionDaoProvider);

  final expense = range.all
      ? await dao.getTotalExpensesAll()
      : await dao.getTotalExpenses(range.start!, range.end!);

  final income = range.all
      ? await dao.getTotalIncomeAll()
      : await dao.getTotalIncome(range.start!, range.end!);

  final transactions = range.all
      ? await dao.getAllTransactions()
      : await dao.getTransactionsBetween(range.start!, range.end!);

  return HomeOverview(
    expense: expense,
    income: income,
    net: income - expense,
    transactions: transactions,
  );
});

final todayTransactionsProvider = FutureProvider.autoDispose<List<Transaction>>(
  (ref) {
    final dao = ref.watch(transactionDaoProvider);

    final now = DateTime.now();

    final start = DateTime(now.year, now.month, now.day);

    final end = start.add(const Duration(days: 1));

    return dao.getTransactionsBetween(start, end);
  },
);
