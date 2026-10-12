
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';
import 'transaction_provider.dart';
import 'budget_provider.dart';
import 'home_provider.dart';
import 'insights_provider.dart';

final transactionControllerProvider =
Provider<TransactionController>((ref) {
  return TransactionController(ref);
});

class TransactionController {
  final Ref ref;

  TransactionController(this.ref);

  /// Refreshes all providers that depend on transaction data.
  void refreshTransactionProviders() {
    ref.invalidate(allTransactionsProvider);
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(homeOverviewProvider);
    ref.invalidate(todayTransactionsProvider);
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

  Future<int> addTransaction(
      TransactionsCompanion transaction,
      ) async {
    final dao = ref.read(transactionDaoProvider);
    final id = await dao.insertTransaction(transaction);

    refreshTransactionProviders();

    return id;
  }

  Future<void> updateTransaction(
      TransactionsCompanion transaction,
      ) async {
    final dao = ref.read(transactionDaoProvider);
    await dao.updateTransaction(transaction);

    refreshTransactionProviders();
  }

  Future<void> deleteTransaction(int id) async {
    final dao = ref.read(transactionDaoProvider);
    await dao.deleteTransaction(id);

    refreshTransactionProviders();
  }
}
