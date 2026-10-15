import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('deleting an account unlinks its transactions and senders', () async {
    final now = DateTime(2026, 10, 15);

    final sourceId = await db.financialSourceDao.insertSource(
      FinancialSourcesCompanion.insert(
        name: 'Nabil Bank',
        type: 'bank',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        type: 'expense',
        amountMinor: 50000,
        financialSourceId: Value(sourceId),
        transactionDate: now,
        source: const Value('sms'),
        createdAt: now,
        updatedAt: now,
      ),
    );

    final provider = await db.smsProviderDao.recordProvider(
      senderId: 'NabilBank',
      displayName: 'Nabil Bank',
      now: now,
    );

    await db.smsProviderDao.assignFinancialSource(
      providerId: provider.id,
      financialSourceId: sourceId,
    );

    await db.financialSourceDao.deleteSourceAndUnlink(sourceId);

    // The account is gone.
    expect(await db.financialSourceDao.getSourceById(sourceId), isNull);

    // Transactions are kept but unlinked, so they no longer reference a row
    // that no longer exists.
    final transactions = await db.select(db.transactions).get();
    expect(transactions, hasLength(1));
    expect(transactions.single.financialSourceId, isNull);

    // The SMS sender is kept but unassigned.
    final providers = await db.smsProviderDao.getAllProviders();
    expect(providers, hasLength(1));
    expect(providers.single.financialSourceId, isNull);
  });

  test('updating an account preserves fields that were not edited', () async {
    final now = DateTime(2026, 10, 15);

    final sourceId = await db.financialSourceDao.insertSource(
      FinancialSourcesCompanion.insert(
        name: 'Old name',
        type: 'bank',
        senderId: const Value('NabilBank'),
        parserId: const Value('nabil'),
        createdAt: now,
        updatedAt: now,
      ),
    );

    final existing =
        (await db.financialSourceDao.getSourceById(sourceId))!;

    final updated = existing.copyWithCompanion(
      FinancialSourcesCompanion(
        name: const Value('New name'),
        type: const Value('wallet'),
        updatedAt: Value(DateTime(2026, 10, 16)),
      ),
    );

    await db.financialSourceDao.updateSource(updated.toCompanion(false));

    final reloaded =
        (await db.financialSourceDao.getSourceById(sourceId))!;
    expect(reloaded.name, 'New name');
    expect(reloaded.type, 'wallet');
    expect(reloaded.senderId, 'NabilBank');
    expect(reloaded.parserId, 'nabil');
    expect(reloaded.isActive, isTrue);
  });
}
