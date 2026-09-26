import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';

final activeCategoriesProvider =
FutureProvider<List<Category>>((ref) {
  final dao = ref.watch(categoryDaoProvider);

  return dao.getActiveCategories();
});

final expenseCategoriesProvider =
FutureProvider<List<Category>>((ref) {
  final dao = ref.watch(categoryDaoProvider);

  return dao.getCategoriesByType('expense');
});

final incomeCategoriesProvider =
FutureProvider<List<Category>>((ref) {
  final dao = ref.watch(categoryDaoProvider);

  return dao.getCategoriesByType('income');
});