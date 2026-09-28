import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'budget_provider.dart';
import 'dao_providers.dart';

final budgetControllerProvider =
Provider<BudgetController>((ref) {
  return BudgetController(ref);
});

class BudgetController {
  final Ref ref;

  BudgetController(this.ref);

  Future<int> addBudget(
      BudgetsCompanion budget,
      ) async {
    final dao = ref.read(budgetDaoProvider);

    final id = await dao.insertBudget(budget);

    _invalidateBudgets();

    return id;
  }

  Future<void> updateBudget(
      BudgetsCompanion budget,
      ) async {
    final dao = ref.read(budgetDaoProvider);

    await dao.updateBudget(budget);

    _invalidateBudgets();
  }

  Future<void> deactivateBudget(int id) async {
    final dao = ref.read(budgetDaoProvider);

    await dao.deactivateBudget(id);

    _invalidateBudgets();
  }

  Future<void> deleteBudget(int id) async {
    final dao = ref.read(budgetDaoProvider);

    await dao.deleteBudget(id);

    _invalidateBudgets();
  }

  Future<int> getBudgetSpent(
      int categoryId,
      DateTime start,
      DateTime end,
      ) {
    final dao = ref.read(budgetDaoProvider);

    return dao.getBudgetSpent(
      categoryId,
      start,
      end,
    );
  }

  void _invalidateBudgets() {
    ref.invalidate(allBudgetsProvider);
    ref.invalidate(activeBudgetsProvider);
    ref.invalidate(budgetSpentProvider);
  }
}