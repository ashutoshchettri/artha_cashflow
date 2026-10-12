import 'package:drift/drift.dart';

import '../../utils/sms_fingerprint.dart';
import '../app_database.dart';
import '../tables/transactions_table.dart';

part 'transaction_dao.g.dart';

@DriftAccessor(tables: [Transactions])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.db);

  /// Manual entries and SMS transactions linked to an account are the only
  /// transactions surfaced in lists and totals. Unlinked SMS transactions
  /// remain stored (so a later re-sync can link them) but are hidden until
  /// their sender is linked to an account.
  Expression<bool> _visibleFor(Transactions tbl) {
    return tbl.source.equals('manual') | tbl.financialSourceId.isNotNull();
  }

  Future<List<Transaction>> getAllTransactions() {
    return (select(transactions)
      ..where((tbl) => _visibleFor(tbl))
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.transactionDate),
      ]))
        .get();
  }

  Future<List<Transaction>> getRecentTransactions({
    int limit = 10,
  }) {
    return (select(transactions)
      ..where((tbl) => _visibleFor(tbl))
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
        _visibleFor(tbl) &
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
        _visibleFor(tbl) &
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
        _visibleFor(tbl) &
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
        _visibleFor(transactions) &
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
        _visibleFor(transactions) &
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
        _visibleFor(transactions) &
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
        _visibleFor(transactions) &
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

  /// Links already-imported SMS transactions from [senderId] to
  /// [financialSourceId]. This makes newly-linked senders take effect
  /// immediately instead of only after the next inbox sync.
  ///
  /// The sender is recomputed from each row's stored raw message so no extra
  /// column is needed. Passing `null` unlinks the sender's transactions.
  Future<int> linkSmsTransactionsForSender({
    required String senderId,
    required int? financialSourceId,
  }) async {
    final candidates = await (select(transactions)
      ..where((tbl) => tbl.source.equals('sms')))
        .get();

    var updated = 0;

    await transaction(() async {
      for (final candidate in candidates) {
        final rawMessage = candidate.rawMessage;
        if (rawMessage == null || rawMessage.isEmpty) continue;

        final reference = smsSourceReference(
          sender: senderId,
          body: rawMessage,
          transactionDate: candidate.transactionDate,
        );

        if (candidate.sourceReference != reference) continue;
        if (candidate.financialSourceId == financialSourceId) continue;

        await (update(transactions)
          ..where((tbl) => tbl.id.equals(candidate.id)))
            .write(
          TransactionsCompanion(
            financialSourceId: Value<int?>(financialSourceId),
            updatedAt: Value(DateTime.now()),
          ),
        );

        updated++;
      }
    });

    return updated;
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