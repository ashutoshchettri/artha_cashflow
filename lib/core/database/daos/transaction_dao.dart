import 'package:drift/drift.dart';

import '../../utils/sms_fingerprint.dart';
import '../app_database.dart';
import '../tables/transactions_table.dart';

part 'transaction_dao.g.dart';

@DriftAccessor(tables: [Transactions])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.db);

  /// Manual entries, subscription charges and SMS transactions linked to an
  /// account are the only transactions surfaced in lists and totals. Unlinked SMS transactions
  /// remain stored (so a later re-sync can link them) but are hidden until
  /// their sender is linked to an account.
  Expression<bool> _visibleFor(Transactions tbl) {
    return tbl.source.isIn(const ['manual', 'subscription']) |
        tbl.financialSourceId.isNotNull();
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

  /// Total of every visible expense, with no date restriction.
  Future<int> getTotalExpensesAll() async {
    final query = selectOnly(transactions)
      ..addColumns([
        transactions.amountMinor.sum(),
      ])
      ..where(_visibleFor(transactions) & transactions.type.equals('expense'));

    final result = await query.getSingle();

    return result.read(transactions.amountMinor.sum()) ?? 0;
  }

  /// Sums every visible transaction whose type is not `'expense'` and not
  /// `'transfer'`. Transfers are internal movements that do not change net
  /// cash position, and `'expense'` is handled by [getTotalExpenses].
  /// Everything else (`'income'`, `'bank'`, `'wallet'`, `'cash'`, …) is
  /// treated as money coming in.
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
        transactions.type.isNotIn(['expense', 'transfer']) &
        transactions.transactionDate.isBiggerOrEqualValue(start) &
        transactions.transactionDate.isSmallerThanValue(end),
      );

    final result = await query.getSingle();

    return result.read(transactions.amountMinor.sum()) ?? 0;
  }

  /// Total of every visible income/incoming transaction, with no date
  /// restriction.
  Future<int> getTotalIncomeAll() async {
    final query = selectOnly(transactions)
      ..addColumns([
        transactions.amountMinor.sum(),
      ])
      ..where(
        _visibleFor(transactions) &
        transactions.type.isNotIn(['expense', 'transfer']),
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

  /// Links already-imported wallet-notification transactions from
  /// [packageName] to [financialSourceId]. The package is embedded in the
  /// stored source reference, so no extra column is needed. Passing `null`
  /// unlinks the wallet's transactions.
  Future<int> linkNotificationTransactionsForPackage({
    required String packageName,
    required int? financialSourceId,
  }) async {
    final prefix = notificationReferencePrefix(packageName);

    final candidates = await (select(transactions)
      ..where(
            (tbl) =>
        tbl.source.equals('notification') &
        tbl.sourceReference.like('$prefix%'),
      ))
        .get();

    var updated = 0;

    await transaction(() async {
      for (final candidate in candidates) {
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

  /// Finds a transaction of [counterpartType] with the same amount within
  /// [window] of [around]. Used to pair the two legs of a bank-to-wallet
  /// transfer (a bank debit and its matching wallet credit).
  ///
  /// Rows already marked as `transfer` never match, so a leg is paired once.
  Future<Transaction?> findTransferCounterpart({
    required int amountMinor,
    required String counterpartType,
    required DateTime around,
    required Duration window,
    List<String> sources = const ['sms', 'notification'],
  }) {
    return (select(transactions)
      ..where(
            (tbl) =>
        tbl.type.equals(counterpartType) &
        tbl.amountMinor.equals(amountMinor) &
        tbl.source.isIn(sources) &
        tbl.transactionDate.isBiggerOrEqualValue(around.subtract(window)) &
        tbl.transactionDate.isSmallerThanValue(around.add(window)),
      )
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.transactionDate),
      ])
      ..limit(1))
        .getSingleOrNull();
  }

  /// Marks a transaction as an internal transfer leg so it is excluded from
  /// income and expense totals.
  Future<void> markAsTransfer(int id) {
    return (update(transactions)
      ..where((tbl) => tbl.id.equals(id)))
        .write(
      TransactionsCompanion(
        type: const Value('transfer'),
        updatedAt: Value(DateTime.now()),
      ),
    );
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