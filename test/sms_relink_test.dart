import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/features/sms_sync/sms_transaction_parser.dart';

void main() {
  late AppDatabase db;

  const sender = 'NabilBank';
  const body =
      'Your account has been debited NPR 500.00 on 12/10/2026 10:30:00. '
      'Remarks: Coffee';

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> insertParsed(ParsedSmsTransaction parsed) {
    return db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        type: parsed.type,
        amountMinor: parsed.amountMinor,
        transactionDate: parsed.transactionDate,
        source: const Value('sms'),
        sourceReference: Value(parsed.sourceReference),
        rawMessage: Value(parsed.rawMessage),
        createdAt: DateTime(2026, 10, 12),
        updatedAt: DateTime(2026, 10, 12),
      ),
    );
  }

  ParsedSmsTransaction parse(String from) {
    final parsed = SmsTransactionParser.parse(
      body: body,
      sender: from,
      receivedAt: DateTime(2026, 10, 12, 11),
    );

    expect(parsed, isNotNull);
    return parsed!;
  }

  test('links transactions imported before the sender was mapped', () async {
    await insertParsed(parse(sender));

    // Hidden until the sender is linked to an account.
    expect(await db.transactionDao.getAllTransactions(), isEmpty);

    final relinked = await db.transactionDao.linkSmsTransactionsForSender(
      senderId: sender,
      financialSourceId: 5,
    );

    expect(relinked, 1);

    final list = await db.transactionDao.getAllTransactions();
    expect(list.length, 1);
    expect(list.single.financialSourceId, 5);

    // Re-linking is idempotent.
    expect(
      await db.transactionDao.linkSmsTransactionsForSender(
        senderId: sender,
        financialSourceId: 5,
      ),
      0,
    );
  });

  test('does not touch transactions from other senders', () async {
    await insertParsed(parse('OtherBank'));

    final relinked = await db.transactionDao.linkSmsTransactionsForSender(
      senderId: sender,
      financialSourceId: 5,
    );

    expect(relinked, 0);
    expect(await db.transactionDao.getAllTransactions(), isEmpty);
  });

  test('unlinking hides previously linked transactions', () async {
    await insertParsed(parse(sender));

    await db.transactionDao.linkSmsTransactionsForSender(
      senderId: sender,
      financialSourceId: 5,
    );
    expect((await db.transactionDao.getAllTransactions()).length, 1);

    await db.transactionDao.linkSmsTransactionsForSender(
      senderId: sender,
      financialSourceId: null,
    );
    expect(await db.transactionDao.getAllTransactions(), isEmpty);

    final all = await db.select(db.transactions).get();
    expect(all.single.financialSourceId, isNull);
  });

  test('relinks messages dated from the SMS timestamp with milliseconds',
      () async {
    // No date in the body, so the parser falls back to the received time,
    // which carries sub-second precision that drift truncates on storage.
    const noDateBody =
        'Your account has been debited NPR 250.00. Remarks: Tea';

    final parsed = SmsTransactionParser.parse(
      body: noDateBody,
      sender: sender,
      receivedAt: DateTime(2026, 10, 12, 11, 15, 30, 450),
    )!;

    await insertParsed(parsed);

    final relinked = await db.transactionDao.linkSmsTransactionsForSender(
      senderId: sender,
      financialSourceId: 9,
    );

    expect(relinked, 1);
  });
}
