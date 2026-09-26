import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';

final insightsTransactionsProvider =
FutureProvider.family<List<Transaction>, DateRange>(
      (ref, range) {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getTransactionsBetween(
      range.start,
      range.end,
    );
  },
);

final expenseTransactionsForRangeProvider =
FutureProvider.family<List<Transaction>, DateRange>(
      (ref, range) {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getExpensesBetween(
      range.start,
      range.end,
    );
  },
);

final incomeTransactionsForRangeProvider =
FutureProvider.family<List<Transaction>, DateRange>(
      (ref, range) {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getIncomeBetween(
      range.start,
      range.end,
    );
  },
);

final monthlyExpenseProvider =
FutureProvider.family<int, DateRange>(
      (ref, range) async {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getTotalExpenses(
      range.start,
      range.end,
    );
  },
);

final monthlyIncomeProvider =
FutureProvider.family<int, DateRange>(
      (ref, range) async {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getTotalIncome(
      range.start,
      range.end,
    );
  },
);

final expensesByCategoryProvider =
FutureProvider.family<Map<int, int>, DateRange>(
      (ref, range) {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getExpensesByCategory(
      range.start,
      range.end,
    );
  },
);

final incomeByCategoryProvider =
FutureProvider.family<Map<int, int>, DateRange>(
      (ref, range) {
    final dao = ref.watch(transactionDaoProvider);

    return dao.getIncomeByCategory(
      range.start,
      range.end,
    );
  },
);

final monthlyNetProvider =
FutureProvider.family<int, DateRange>(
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