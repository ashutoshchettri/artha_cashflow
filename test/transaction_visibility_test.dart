import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  final start = DateTime(2026, 1, 1);
  final end = DateTime(2026, 2, 1);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> insertTransaction({
    required String source,
    required String type,
    required int amountMinor,
    required DateTime date,
    int? financialSourceId,
    String? sourceReference,
  }) {
    return db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        type: type,
        amountMinor: amountMinor,
        transactionDate: date,
        financialSourceId: Value(financialSourceId),
        source: Value(source),
        sourceReference: Value(sourceReference),
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      ),
    );
  }

  group('transaction visibility', () {
    test(
      'excludes unlinked SMS from lists and totals while keeping manual and '
      'linked SMS',
      () async {
        await insertTransaction(
          source: 'manual',
          type: 'expense',
          amountMinor: 1000,
          date: DateTime(2026, 1, 5),
        );
        await insertTransaction(
          source: 'sms',
          type: 'expense',
          amountMinor: 2000,
          date: DateTime(2026, 1, 6),
          financialSourceId: 7,
          sourceReference: 'sms:linked-expense',
        );
        await insertTransaction(
          source: 'sms',
          type: 'expense',
          amountMinor: 4000,
          date: DateTime(2026, 1, 7),
          sourceReference: 'sms:unlinked-expense',
        );
        await insertTransaction(
          source: 'manual',
          type: 'income',
          amountMinor: 5000,
          date: DateTime(2026, 1, 8),
        );
        await insertTransaction(
          source: 'sms',
          type: 'income',
          amountMinor: 6000,
          date: DateTime(2026, 1, 9),
          financialSourceId: 7,
          sourceReference: 'sms:linked-income',
        );
        await insertTransaction(
          source: 'sms',
          type: 'income',
          amountMinor: 8000,
          date: DateTime(2026, 1, 10),
          sourceReference: 'sms:unlinked-income',
        );

        expect(await db.transactionDao.getTotalExpenses(start, end), 3000);
        expect(await db.transactionDao.getTotalIncome(start, end), 11000);

        final list =
            await db.transactionDao.getTransactionsBetween(start, end);
        expect(list.length, 4);
        expect(
          list.every(
            (t) => t.source == 'manual' || t.financialSourceId != null,
          ),
          isTrue,
        );

        expect(
          (await db.transactionDao.getAllTransactions()).length,
          4,
        );
        expect(
          (await db.transactionDao.getRecentTransactions()).length,
          4,
        );
      },
    );

    test('keeps showing linked SMS after the sender is linked', () async {
      // Simulate an SMS imported while the sender was unlinked.
      await insertTransaction(
        source: 'sms',
        type: 'expense',
        amountMinor: 1500,
        date: DateTime(2026, 1, 5),
        sourceReference: 'sms:retro-link',
      );

      var list = await db.transactionDao.getTransactionsBetween(start, end);
      expect(list, isEmpty);
      expect(await db.transactionDao.getTotalExpenses(start, end), 0);

      // A later synced duplicate with a linked account backfills the source.
      await db.transactionDao.insertSmsTransactionIfNew(
        TransactionsCompanion.insert(
          type: 'expense',
          amountMinor: 1500,
          transactionDate: DateTime(2026, 1, 5),
          financialSourceId: const Value(3),
          source: const Value('sms'),
          sourceReference: const Value('sms:retro-link'),
          createdAt: DateTime(2026, 1, 5),
          updatedAt: DateTime(2026, 1, 5),
        ),
      );

      list = await db.transactionDao.getTransactionsBetween(start, end);
      expect(list.length, 1);
      expect(list.single.financialSourceId, 3);
      expect(await db.transactionDao.getTotalExpenses(start, end), 1500);
    });
  });
}
