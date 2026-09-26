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
FutureProvider.family<List<Budget>, int>((ref, categoryId) {
  final dao = ref.watch(budgetDaoProvider);

  return dao.getBudgetsForCategory(categoryId);
});