import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/transactions_table.dart';

part 'transaction_dao.g.dart';

@DriftAccessor(tables: [Transactions])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.db);

  Future<List<Transaction>> getAllTransactions() {
    return (select(transactions)
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.transactionDate),
      ]))
        .get();
  }

  Future<List<Transaction>> getRecentTransactions({
    int limit = 10,
  }) {
    return (select(transactions)
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.transactionDate),
      ])
      ..limit(limit))
        .get();
  }

  Future<Transaction?> getTransactionById(int id) {
    return (select(transactions)
      ..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<Transaction>> getTransactionsBetween(
      DateTime start,
      DateTime end,
      ) {
    return (select(transactions)
      ..where(
            (tbl) =>
        tbl.transactionDate.isBiggerOrEqualValue(start) &
        tbl.transactionDate.isSmallerThanValue(end),
      )
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.transactionDate),
      ]))
        .get();
  }

  Future<List<Transaction>> getExpensesBetween(
      DateTime start,
      DateTime end,
      ) {
    return (select(transactions)
      ..where(
            (tbl) =>
        tbl.type.equals('expense') &
        tbl.transactionDate.isBiggerOrEqualValue(start) &
        tbl.transactionDate.isSmallerThanValue(end),
      )
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.transactionDate),
      ]))
        .get();
  }

  Future<List<Transaction>> getIncomeBetween(
      DateTime start,
      DateTime end,
      ) {
    return (select(transactions)
      ..where(
            (tbl) =>
        tbl.type.equals('income') &
        tbl.transactionDate.isBiggerOrEqualValue(start) &
        tbl.transactionDate.isSmallerThanValue(end),
      )
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.transactionDate),
      ]))
        .get();
  }

  Future<int> insertTransaction(
      TransactionsCompanion transaction,
      ) {
    return into(transactions).insert(transaction);
  }

  Future<bool> updateTransaction(
      TransactionsCompanion transaction,
      ) {
    return update(transactions).replace(transaction);
  }

  Future<int> deleteTransaction(int id) {
    return (delete(transactions)
      ..where((tbl) => tbl.id.equals(id)))
        .go();
  }

  Future<int> getTotalExpenses(
      DateTime start,
      DateTime end,
      ) async {
    final query = selectOnly(transactions)
      ..addColumns([
        transactions.amountMinor.sum(),
      ])
      ..where(
        transactions.type.equals('expense') &
        transactions.transactionDate.isBiggerOrEqualValue(start) &
        transactions.transactionDate.isSmallerThanValue(end),
      );

    final result = await query.getSingle();

    return result.read(transactions.amountMinor.sum()) ?? 0;
  }

  Future<int> getTotalIncome(
      DateTime start,
      DateTime end,
      ) async {
    final query = selectOnly(transactions)
      ..addColumns([
        transactions.amountMinor.sum(),
      ])
      ..where(
        transactions.type.equals('income') &
        transactions.transactionDate.isBiggerOrEqualValue(start) &
        transactions.transactionDate.isSmallerThanValue(end),
      );

    final result = await query.getSingle();

    return result.read(transactions.amountMinor.sum()) ?? 0;
  }

  Future<Map<int, int>> getExpensesByCategory(
      DateTime start,
      DateTime end,
      ) async {
    final query = selectOnly(transactions)
      ..addColumns([
        transactions.categoryId,
        transactions.amountMinor.sum(),
      ])
      ..where(
        transactions.type.equals('expense') &
        transactions.transactionDate.isBiggerOrEqualValue(start) &
        transactions.transactionDate.isSmallerThanValue(end),
      )
      ..groupBy([
        transactions.categoryId,
      ]);

    final rows = await query.get();

    return {
      for (final row in rows)
        if (row.read(transactions.categoryId) != null)
          row.read(transactions.categoryId)!:
          row.read(transactions.amountMinor.sum()) ?? 0,
    };
  }

  Future<Map<int, int>> getIncomeByCategory(
      DateTime start,
      DateTime end,
      ) async {
    final query = selectOnly(transactions)
      ..addColumns([
        transactions.categoryId,
        transactions.amountMinor.sum(),
      ])
      ..where(
        transactions.type.equals('income') &
        transactions.transactionDate.isBiggerOrEqualValue(start) &
        transactions.transactionDate.isSmallerThanValue(end),
      )
      ..groupBy([
        transactions.categoryId,
      ]);

    final rows = await query.get();

    return {
      for (final row in rows)
        if (row.read(transactions.categoryId) != null)
          row.read(transactions.categoryId)!:
          row.read(transactions.amountMinor.sum()) ?? 0,
    };
  }

  Future<int?> insertSmsTransactionIfNew(
      TransactionsCompanion companion,
      ) async {
    final reference = companion.sourceReference.value;

    if (reference == null || reference.isEmpty) {
      throw ArgumentError(
        'SMS transactions must have a source reference.',
      );
    }

    return transaction(() async {
      final existing = await (select(transactions)
        ..where(
              (tbl) => tbl.sourceReference.equals(reference),
        ))
          .getSingleOrNull();

      if (existing != null) {
        final linkedSourceId = companion.financialSourceId.value;

        if (existing.financialSourceId == null &&
            companion.financialSourceId.present &&
            linkedSourceId != null) {
          await (update(transactions)
            ..where((tbl) => tbl.id.equals(existing.id)))
              .write(
            TransactionsCompanion(
              financialSourceId: Value(linkedSourceId),
              updatedAt: Value(DateTime.now()),
            ),
          );
        }

        return null;
      }

      return into(transactions).insert(companion);
    });
  }
}