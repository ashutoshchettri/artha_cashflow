import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/budgets_table.dart';
import '../tables/transactions_table.dart';

part 'budget_dao.g.dart';

@DriftAccessor(
  tables: [
    Budgets,
    Transactions,
  ],
)
class BudgetDao extends DatabaseAccessor<AppDatabase>
    with _$BudgetDaoMixin {
  BudgetDao(super.db);

  Future<List<Budget>> getAllBudgets() {
    return (select(budgets)
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.startDate),
      ]))
        .get();
  }

  Future<List<Budget>> getActiveBudgets() {
    return (select(budgets)
      ..where((tbl) => tbl.isActive.equals(true))
      ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.startDate),
      ]))
        .get();
  }

  Future<List<Budget>> getBudgetsForCategory(int categoryId) {
    return (select(budgets)
      ..where(
            (tbl) =>
        tbl.categoryId.equals(categoryId) &
        tbl.isActive.equals(true),
      )
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.startDate),
      ]))
        .get();
  }

  Future<Budget?> getBudgetById(int id) {
    return (select(budgets)
      ..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insertBudget(
      BudgetsCompanion budget,
      ) {
    return into(budgets).insert(budget);
  }

  Future<bool> updateBudget(
      BudgetsCompanion budget,
      ) {
    return update(budgets).replace(budget);
  }

  Future<void> deactivateBudget(int id) {
    return (update(budgets)
      ..where((tbl) => tbl.id.equals(id)))
        .write(
      const BudgetsCompanion(
        isActive: Value(false),
      ),
    );
  }

  Future<int> deleteBudget(int id) {
    return (delete(budgets)
      ..where((tbl) => tbl.id.equals(id)))
        .go();
  }

  Future<int> getBudgetSpent(
      int categoryId,
      DateTime start,
      DateTime end,
      ) async {
    final query = selectOnly(transactions)
      ..addColumns([
        transactions.amountMinor.sum(),
      ])
      ..where(
        transactions.categoryId.equals(categoryId) &
        transactions.type.equals('expense') &
        transactions.transactionDate.isBiggerOrEqualValue(start) &
        transactions.transactionDate.isSmallerThanValue(end),
      );

    final result = await query.getSingle();

    return result.read(transactions.amountMinor.sum()) ?? 0;
  }
}