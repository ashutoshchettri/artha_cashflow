import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/categories_table.dart';

part 'category_dao.g.dart';

@DriftAccessor(tables: [Categories])
class CategoryDao extends DatabaseAccessor<AppDatabase>
    with _$CategoryDaoMixin {
  CategoryDao(super.db);

  Future<List<Category>> getActiveCategories() {
    return (select(categories)
      ..where((tbl) => tbl.isActive.equals(true))
      ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.name),
      ]))
        .get();
  }

  Future<List<Category>> getCategoriesByType(String type) {
    return (select(categories)
      ..where(
            (tbl) =>
        tbl.type.equals(type) &
        tbl.isActive.equals(true),
      )
      ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.name),
      ]))
        .get();
  }

  Future<Category?> getCategoryById(int id) {
    return (select(categories)
      ..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insertCategory(CategoriesCompanion category) {
    return into(categories).insert(category);
  }

  Future<bool> updateCategory(CategoriesCompanion category) {
    return update(categories).replace(
      category,
    );
  }

  Future<void> deactivateCategory(int id) {
    return (update(categories)
      ..where((tbl) => tbl.id.equals(id)))
        .write(
      const CategoriesCompanion(
        isActive: Value(false),
      ),
    );
  }
}