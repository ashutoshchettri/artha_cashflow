import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'category_provider.dart';
import 'dao_providers.dart';

final categoryControllerProvider =
Provider<CategoryController>((ref) {
  return CategoryController(ref);
});

class CategoryController {
  final Ref ref;

  CategoryController(this.ref);

  Future<int> addCategory(
      CategoriesCompanion category,
      ) async {
    final dao = ref.read(categoryDaoProvider);

    final id = await dao.insertCategory(category);

    _invalidateCategories();

    return id;
  }

  Future<void> updateCategory(
      CategoriesCompanion category,
      ) async {
    final dao = ref.read(categoryDaoProvider);

    await dao.updateCategory(category);

    _invalidateCategories();
  }

  Future<void> deactivateCategory(int id) async {
    final dao = ref.read(categoryDaoProvider);

    await dao.deactivateCategory(id);

    _invalidateCategories();
  }

  void _invalidateCategories() {
    ref.invalidate(activeCategoriesProvider);
    ref.invalidate(expenseCategoriesProvider);
    ref.invalidate(incomeCategoriesProvider);
  }
}