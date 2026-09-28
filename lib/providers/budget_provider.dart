import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';

final allBudgetsProvider =
FutureProvider<List<Budget>>((ref) {
  final dao = ref.watch(budgetDaoProvider);

  return dao.getAllBudgets();
});

final activeBudgetsProvider =
FutureProvider<List<Budget>>((ref) {
  final dao = ref.watch(budgetDaoProvider);

  return dao.getActiveBudgets();
});

final budgetsForCategoryProvider =
FutureProvider.autoDispose.family<List<Budget>, int>(
      (ref, categoryId) {
    final dao = ref.watch(budgetDaoProvider);

    return dao.getBudgetsForCategory(categoryId);
  },
);

class BudgetSpentParams {
  final int categoryId;
  final DateTime start;
  final DateTime end;

  const BudgetSpentParams({
    required this.categoryId,
    required this.start,
    required this.end,
  });

  @override
  bool operator ==(Object other) {
    return other is BudgetSpentParams &&
        other.categoryId == categoryId &&
        other.start == start &&
        other.end == end;
  }

  @override
  int get hashCode {
    return Object.hash(
      categoryId,
      start,
      end,
    );
  }
}

final budgetSpentProvider =
FutureProvider.autoDispose.family<int, BudgetSpentParams>(
      (ref, params) {
    final dao = ref.watch(budgetDaoProvider);

    return dao.getBudgetSpent(
      params.categoryId,
      params.start,
      params.end,
    );
  },
);