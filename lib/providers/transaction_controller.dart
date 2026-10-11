import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';
import 'transaction_provider.dart';
import 'budget_provider.dart';
import 'insights_provider.dart';

final transactionControllerProvider =
Provider<TransactionController>((ref) {
  return TransactionController(ref);
});

class TransactionController {
  final Ref ref;

  TransactionController(this.ref);

  Future<int> addTransaction(
      TransactionsCompanion transaction,
      ) async {
    final dao = ref.read(transactionDaoProvider);

    final id = await dao.insertTransaction(transaction);

    ref.invalidate(allTransactionsProvider);
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(budgetSpentProvider);
    ref.invalidate(insightsTransactionsProvider);
    ref.invalidate(expenseTransactionsForRangeProvider);
    ref.invalidate(incomeTransactionsForRangeProvider);
    ref.invalidate(monthlyExpenseProvider);
    ref.invalidate(monthlyIncomeProvider);
    ref.invalidate(expensesByCategoryProvider);
    ref.invalidate(incomeByCategoryProvider);
    ref.invalidate(monthlyNetProvider);

    return id;
  }

  Future<void> updateTransaction(
      TransactionsCompanion transaction,
      ) async {
    final dao = ref.read(transactionDaoProvider);

    await dao.updateTransaction(transaction);

    ref.invalidate(allTransactionsProvider);
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(budgetSpentProvider);
    ref.invalidate(insightsTransactionsProvider);
    ref.invalidate(expenseTransactionsForRangeProvider);
    ref.invalidate(incomeTransactionsForRangeProvider);
    ref.invalidate(monthlyExpenseProvider);
    ref.invalidate(monthlyIncomeProvider);
    ref.invalidate(expensesByCategoryProvider);
    ref.invalidate(incomeByCategoryProvider);
    ref.invalidate(monthlyNetProvider);
  }

  Future<void> deleteTransaction(int id) async {
    final dao = ref.read(transactionDaoProvider);

    await dao.deleteTransaction(id);

    ref.invalidate(allTransactionsProvider);
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(budgetSpentProvider);
    ref.invalidate(insightsTransactionsProvider);
    ref.invalidate(expenseTransactionsForRangeProvider);
    ref.invalidate(incomeTransactionsForRangeProvider);
    ref.invalidate(monthlyExpenseProvider);
    ref.invalidate(monthlyIncomeProvider);
    ref.invalidate(expensesByCategoryProvider);
    ref.invalidate(incomeByCategoryProvider);
    ref.invalidate(monthlyNetProvider);
  }
}