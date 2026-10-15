import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';

// Every provider here is keyed by the month or range the Insights page is
// showing. They are `autoDispose` so browsing through months does not pin one
// cached transaction list per month visited for the rest of the session — that
// is unbounded memory growth, and the resulting garbage collection is CPU and
// battery spent for data the user has already scrolled past.

final insightsTransactionsProvider =
FutureProvider.autoDispose.family<List<Transaction>, DateRange>(
      (ref, range) {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getTransactionsBetween(
      range.start,
      range.end,
    );
  },
);

final expenseTransactionsForRangeProvider =
FutureProvider.autoDispose.family<List<Transaction>, DateRange>(
      (ref, range) {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getExpensesBetween(
      range.start,
      range.end,
    );
  },
);

final incomeTransactionsForRangeProvider =
FutureProvider.autoDispose.family<List<Transaction>, DateRange>(
      (ref, range) {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getIncomeBetween(
      range.start,
      range.end,
    );
  },
);

final monthlyExpenseProvider =
FutureProvider.autoDispose.family<int, DateRange>(
      (ref, range) async {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getTotalExpenses(
      range.start,
      range.end,
    );
  },
);

final monthlyIncomeProvider =
FutureProvider.autoDispose.family<int, DateRange>(
      (ref, range) async {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getTotalIncome(
      range.start,
      range.end,
    );
  },
);

final expensesByCategoryProvider =
FutureProvider.autoDispose.family<Map<int, int>, DateRange>(
      (ref, range) {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getExpensesByCategory(
      range.start,
      range.end,
    );
  },
);

final incomeByCategoryProvider =
FutureProvider.autoDispose.family<Map<int, int>, DateRange>(
      (ref, range) {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getIncomeByCategory(
      range.start,
      range.end,
    );
  },
);

final monthlyNetProvider =
FutureProvider.autoDispose.family<int, DateRange>(
      (ref, range) async {
    final income = await ref.watch(
      monthlyIncomeProvider(range).future,
    );

    final expense = await ref.watch(
      monthlyExpenseProvider(range).future,
    );

    return income - expense;
  },
);

class DateRange {
  final DateTime start;
  final DateTime end;

  const DateRange({
    required this.start,
    required this.end,
  });

  @override
  bool operator ==(Object other) {
    return other is DateRange &&
        other.start == start &&
        other.end == end;
  }

  @override
  int get hashCode => Object.hash(start, end);
}