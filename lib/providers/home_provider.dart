import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';

class HomeDateRange {
  final DateTime start;
  final DateTime end;

  const HomeDateRange({
    required this.start,
    required this.end,
  });

  @override
  bool operator ==(Object other) {
    return other is HomeDateRange &&
        other.start == start &&
        other.end == end;
  }

  @override
  int get hashCode =>
      Object.hash(start, end);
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

final homeOverviewProvider =
FutureProvider.autoDispose.family<
    HomeOverview,
    HomeDateRange>(
      (ref, range) async {
    final dao =
    ref.watch(transactionDaoProvider);

    final expense =
    await dao.getTotalExpenses(
      range.start,
      range.end,
    );

    final income =
    await dao.getTotalIncome(
      range.start,
      range.end,
    );

    final transactions =
    await dao.getTransactionsBetween(
      range.start,
      range.end,
    );

    return HomeOverview(
      expense: expense,
      income: income,
      net: income - expense,
      transactions: transactions,
    );
  },
);

final todayTransactionsProvider =
FutureProvider.autoDispose<
    List<Transaction>>((ref) {
  final dao =
  ref.watch(transactionDaoProvider);

  final now = DateTime.now();

  final start = DateTime(
    now.year,
    now.month,
    now.day,
  );

  final end = start.add(
    const Duration(days: 1),
  );

  return dao.getTransactionsBetween(
    start,
    end,
  );
});