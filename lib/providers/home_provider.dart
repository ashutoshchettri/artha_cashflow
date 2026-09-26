import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dao_providers.dart';
import 'transaction_provider.dart';

final currentMonthStartProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();

  return DateTime(
    now.year,
    now.month,
    1,
  );
});

final currentMonthEndProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();

  return DateTime(
    now.year,
    now.month + 1,
    1,
  );
});

final currentMonthExpenseProvider =
FutureProvider<int>((ref) {
  final dao = ref.watch(transactionDaoProvider);

  final start = ref.watch(currentMonthStartProvider);
  final end = ref.watch(currentMonthEndProvider);

  return dao.getTotalExpenses(start, end);
});

final currentMonthIncomeProvider =
FutureProvider<int>((ref) {
  final dao = ref.watch(transactionDaoProvider);

  final start = ref.watch(currentMonthStartProvider);
  final end = ref.watch(currentMonthEndProvider);

  return dao.getTotalIncome(start, end);
});

final currentMonthNetProvider =
FutureProvider<int>((ref) async {
  final income = await ref.watch(
    currentMonthIncomeProvider.future,
  );

  final expense = await ref.watch(
    currentMonthExpenseProvider.future,
  );

  return income - expense;
});

final homeRecentTransactionsProvider =
FutureProvider((ref) {
  return ref.watch(recentTransactionsProvider.future);
});

final homeActiveBudgetsProvider =
FutureProvider((ref) {
  final dao = ref.watch(budgetDaoProvider);

  return dao.getActiveBudgets();
});

final homeActiveLoansProvider =
FutureProvider((ref) {
  final dao = ref.watch(loanDaoProvider);

  return dao.getActiveLoans();
});

final totalLentProvider =
FutureProvider<int>((ref) async {
  final dao = ref.watch(loanDaoProvider);

  final loans = await dao.getLoansByType('lent');

  var total = 0;

  for (final loan in loans) {
    total += await dao.getRemainingAmount(loan.id);
  }

  return total;
});

final totalBorrowedProvider =
FutureProvider<int>((ref) async {
  final dao = ref.watch(loanDaoProvider);

  final loans = await dao.getLoansByType('borrowed');

  var total = 0;

  for (final loan in loans) {
    total += await dao.getRemainingAmount(loan.id);
  }

  return total;
});