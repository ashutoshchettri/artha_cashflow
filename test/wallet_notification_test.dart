import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/features/notifications/wallet_catalog.dart';
import 'package:artha_cashflow/features/notifications/wallet_notification_parser.dart';
import 'package:artha_cashflow/features/notifications/wallet_notification_service.dart';

WalletNotificationPayload _payload({
  String packageName = 'com.esewa.android',
  String? title = 'eSewa',
  String? text,
  DateTime? postedAt,
}) {
  return WalletNotificationPayload(
    packageName: packageName,
    walletName: 'eSewa',
    title: title,
    text: text,
    bigText: null,
    postedAt: postedAt ?? DateTime(2026, 10, 12, 11, 30),
  );
}

void main() {
  group('WalletNotificationParser', () {
    ParsedWalletNotification? parse(String text) =>
        WalletNotificationParser.parse(
          packageName: 'com.esewa.android',
          title: 'eSewa',
          text: text,
          postedAt: DateTime(2026, 10, 12, 11, 30),
        );

    test('parses a wallet debit as an expense', () {
      final parsed = parse('Rs. 500.00 has been debited from your eSewa balance.');

      expect(parsed, isNotNull);
      expect(parsed!.type, 'expense');
      expect(parsed.amountMinor, 50000);
    });

    test('parses a wallet credit as income', () {
      final parsed = parse('Rs. 1,000 has been credited to your eSewa account.');

      expect(parsed, isNotNull);
      expect(parsed!.type, 'income');
      expect(parsed.amountMinor, 100000);
    });

    test('extracts the merchant from a payment', () {
      final parsed = parse('You have sent Rs. 250 to Coffee House.');

      expect(parsed, isNotNull);
      expect(parsed!.type, 'expense');
      expect(parsed.merchant, 'Coffee House');
    });

    test('extracts the sender of a received payment', () {
      final parsed = parse('Rs. 900 received from Ram Bahadur.');

      expect(parsed, isNotNull);
      expect(parsed!.type, 'income');
      expect(parsed.merchant, 'Ram Bahadur');
    });

    test('uses the date embedded in the notification when present', () {
      final parsed = parse('Rs. 500 debited on 01/10/2026 09:15:00.');

      expect(parsed, isNotNull);
      expect(parsed!.transactionDate, DateTime(2026, 10, 1, 9, 15));
    });

    test('ignores notifications without an amount', () {
      expect(parse('Your eSewa login was successful.'), isNull);
    });

    test('ignores ambiguous notifications', () {
      expect(parse('Rs. 500 debited and then credited.'), isNull);
    });

    test('builds a package-scoped source reference', () {
      final parsed = parse('Rs. 500 has been debited.')!;

      expect(parsed.sourceReference, startsWith('notification:com.esewa.android:'));
    });
  });

  group('WalletNotificationService', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    Future<int> addWalletSource(String packageName) {
      final now = DateTime(2026, 10, 1);

      return db.financialSourceDao.insertSource(
        FinancialSourcesCompanion.insert(
          name: 'eSewa',
          type: 'wallet',
          logoPath: Value('app://$packageName'),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    test('records a wallet notification as a hidden transaction', () async {
      final result = await WalletNotificationService.instance.record(
        [_payload(text: 'Rs. 500.00 has been debited.')],
        database: db,
      );

      expect(result.imported, 1);

      // Unlinked notifications stay out of lists and totals.
      expect(await db.transactionDao.getAllTransactions(), isEmpty);

      final all = await db.select(db.transactions).get();
      expect(all.length, 1);
      expect(all.single.source, 'notification');
    });

    test('links a notification to the wallet account when it exists',
        () async {
      final sourceId = await addWalletSource('com.esewa.android');

      await WalletNotificationService.instance.record(
        [_payload(text: 'Rs. 500.00 has been debited.')],
        database: db,
      );

      final list = await db.transactionDao.getAllTransactions();
      expect(list.length, 1);
      expect(list.single.financialSourceId, sourceId);
    });

    test('does not record the same notification twice', () async {
      final incoming = 'Rs. 500.00 has been debited.';

      final first = await WalletNotificationService.instance.record(
        [_payload(text: incoming)],
        database: db,
      );
      final second = await WalletNotificationService.instance.record(
        [_payload(text: incoming)],
        database: db,
      );

      expect(first.imported, 1);
      expect(second.imported, 0);
      expect(second.skipped, 1);

      final all = await db.select(db.transactions).get();
      expect(all.length, 1);
    });

    test('pairs a wallet credit with the matching bank debit as a transfer',
        () async {
      await addWalletSource('com.esewa.android');

      final when = DateTime(2026, 10, 12, 10, 0);

      // The user's bank SMS: money leaving the bank account.
      await db.transactionDao.insertTransaction(
        TransactionsCompanion.insert(
          type: 'expense',
          amountMinor: 100000,
          transactionDate: when,
          financialSourceId: const Value(1),
          source: const Value('sms'),
          sourceReference: const Value('sms:bank-debit'),
          createdAt: when,
          updatedAt: when,
        ),
      );

      final result = await WalletNotificationService.instance.record(
        [
          _payload(
            text: 'Rs. 1,000 has been credited to your eSewa account.',
            postedAt: when.add(const Duration(minutes: 5)),
          ),
        ],
        database: db,
      );

      expect(result.imported, 1);
      expect(result.transfers, 1);

      final rows = await db.select(db.transactions).get();
      expect(rows.every((t) => t.type == 'transfer'), isTrue);

      // A transfer is neither income nor expense.
      final start = DateTime(2026, 10, 1);
      final end = DateTime(2026, 11, 1);
      expect(await db.transactionDao.getTotalExpenses(start, end), 0);
      expect(await db.transactionDao.getTotalIncome(start, end), 0);
    });

    test('does not treat a wallet payment as a transfer', () async {
      final result = await WalletNotificationService.instance.record(
        [_payload(text: 'Rs. 500.00 has been debited at Coffee House.')],
        database: db,
      );

      expect(result.imported, 1);
      expect(result.transfers, 0);

      final rows = await db.select(db.transactions).get();
      expect(rows.single.type, 'expense');
    });

    test('relinks earlier notifications once a wallet account is created',
        () async {
      // Recorded before the wallet was linked to an account.
      await WalletNotificationService.instance.record(
        [_payload(text: 'Rs. 500.00 has been debited.')],
        database: db,
      );

      expect(await db.transactionDao.getAllTransactions(), isEmpty);

      final sourceId = await addWalletSource('com.esewa.android');

      final updated =
          await db.transactionDao.linkNotificationTransactionsForPackage(
        packageName: 'com.esewa.android',
        financialSourceId: sourceId,
      );

      expect(updated, 1);

      final list = await db.transactionDao.getAllTransactions();
      expect(list.length, 1);
      expect(list.single.financialSourceId, sourceId);

      // Re-linking is idempotent.
      expect(
        await db.transactionDao.linkNotificationTransactionsForPackage(
          packageName: 'com.esewa.android',
          financialSourceId: sourceId,
        ),
        0,
      );
    });
  });
}
