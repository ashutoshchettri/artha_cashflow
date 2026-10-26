import 'dart:io';

import 'package:artha_cashflow/core/currency/exchange_rates.dart';
import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/core/database/services/backup_service.dart';
import 'package:artha_cashflow/core/utils/billing_cycle.dart';
import 'package:artha_cashflow/features/subscriptions/subscriptions_page.dart';
import 'package:artha_cashflow/providers/database_provider.dart';
import 'package:artha_cashflow/providers/exchange_rate_provider.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('billing cycle', () {
    test('monthly renewals keep the anchor day through short months', () {
      final jan31 = DateTime(2026, 1, 31);
      final feb = advanceBillingDate(jan31, BillingCycle.monthly, anchorDay: 31)!;
      final mar = advanceBillingDate(feb, BillingCycle.monthly, anchorDay: 31)!;

      expect(feb, DateTime(2026, 2, 28));
      expect(mar, DateTime(2026, 3, 31));
    });

    test('anchor day follows a moved billing date', () {
      final start = DateTime(2026, 1, 31);

      // Clamped start day: keep the original anchor.
      expect(billingAnchorDay(start, DateTime(2026, 2, 28)), 31);
      // User moved the date to the 15th: renew on the 15th.
      expect(billingAnchorDay(start, DateTime(2026, 4, 15)), 15);
    });

    test('weekly, quarterly and yearly advance by the right amount', () {
      final date = DateTime(2026, 12, 29);

      expect(
        advanceBillingDate(date, BillingCycle.weekly),
        DateTime(2027, 1, 5),
      );
      expect(
        advanceBillingDate(date, BillingCycle.quarterly),
        DateTime(2027, 3, 29),
      );
      expect(
        advanceBillingDate(DateTime(2028, 2, 29), BillingCycle.yearly),
        DateTime(2029, 2, 28),
      );
      expect(advanceBillingDate(date, BillingCycle.once), isNull);
    });

    test('costs normalise to per-month and per-year', () {
      expect(monthlyEquivalentMinor(120000, BillingCycle.yearly), 10000);
      expect(monthlyEquivalentMinor(30000, BillingCycle.quarterly), 10000);
      expect(monthlyEquivalentMinor(1200, BillingCycle.weekly), 5200);
      expect(monthlyEquivalentMinor(99900, BillingCycle.once), 0);
      expect(yearlyEquivalentMinor(2000, BillingCycle.monthly), 24000);
    });

    test('daysUntil counts calendar days', () {
      final today = DateTime(2026, 10, 26, 23, 59);

      expect(daysUntil(DateTime(2026, 10, 26), today: today), 0);
      expect(daysUntil(DateTime(2026, 10, 27, 0, 1), today: today), 1);
      expect(daysUntil(DateTime(2026, 10, 20), today: today), -6);
    });

    test('a payment can be recorded only when the charge is due', () {
      final today = DateTime(2026, 10, 26);

      expect(canRecordPayment(DateTime(2026, 10, 1), today: today), isTrue);
      expect(canRecordPayment(DateTime(2026, 10, 29), today: today), isTrue);
      expect(canRecordPayment(DateTime(2026, 10, 30), today: today), isFalse);
      expect(canRecordPayment(DateTime(2026, 11, 26), today: today), isFalse);
      expect(canRecordPayment(null, today: today), isFalse);
    });
  });

  group('subscription payments', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
    tearDown(() async => db.close());

    Future<int> addSubscription({
      String cycle = 'monthly',
      DateTime? start,
      int amountMinor = 150000,
      String currency = 'USD',
    }) {
      final now = DateTime.now();
      final date = start ?? DateTime(2026, 1, 31);

      return db.subscriptionDao.insertSubscription(
        SubscriptionsCompanion.insert(
          name: 'Claude Pro',
          iconKey: const Value('ai'),
          amountMinor: amountMinor,
          currency: Value(currency),
          billingCycle: Value(cycle),
          startDate: date,
          nextBillingDate: Value(date),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    test('marking paid records a visible expense and advances the date',
            () async {
      final id = await addSubscription();

      await db.subscriptionDao.recordPayment(
        subscriptionId: id,
        localCurrency: 'USD',
        amountMinor: 150000,
        paymentDate: DateTime(2026, 1, 31, 10),
      );

      final subscription = await db.subscriptionDao.getSubscriptionById(id);
      expect(subscription!.nextBillingDate, DateTime(2026, 2, 28));
      expect(subscription.status, 'active');

      // The charge shows up in regular transaction lists and totals.
      final transactions = await db.transactionDao.getAllTransactions();
      expect(transactions, hasLength(1));
      expect(transactions.single.type, 'expense');
      expect(transactions.single.source, 'subscription');
      expect(transactions.single.merchant, 'Claude Pro');
      expect(await db.transactionDao.getTotalExpensesAll(), 150000);

      final payments =
      await db.subscriptionDao.getPaymentsForSubscription(id);
      expect(payments.single.transactionId, transactions.single.id);
      expect(payments.single.periodDate, DateTime(2026, 1, 31));

      // The next renewal goes back to the 31st after February.
      await db.subscriptionDao.recordPayment(
        subscriptionId: id,
        localCurrency: 'USD',
        amountMinor: 150000,
        paymentDate: DateTime(2026, 2, 28),
      );
      final again = await db.subscriptionDao.getSubscriptionById(id);
      expect(again!.nextBillingDate, DateTime(2026, 3, 31));
      expect(await db.subscriptionDao.getTotalPaid(id), 300000);
    });

    test('dollar prices are converted to the app currency when paid',
            () async {
      final id = await addSubscription(amountMinor: 2000); // $20.00

      await db.subscriptionDao.recordPayment(
        subscriptionId: id,
        localCurrency: 'NPR',
        exchangeRate: 152.24,
        amountMinor: 2000,
        paymentDate: DateTime(2026, 1, 31),
      );

      final transaction =
          (await db.transactionDao.getAllTransactions()).single;
      expect(transaction.amountMinor, 304480); // NPR 3,044.80
      expect(transaction.currency, 'NPR');
      expect(transaction.note, contains('USD 20.00 @ 152.24'));

      final payment =
          (await db.subscriptionDao.getPaymentsForSubscription(id)).single;
      expect(payment.amountMinor, 304480);
      expect(payment.originalAmountMinor, 2000);
      expect(payment.originalCurrency, 'USD');
      expect(payment.exchangeRate, 152.24);
      expect(await db.subscriptionDao.getTotalPaid(id), 304480);
    });

    test('a period that is already paid cannot be paid twice', () async {
      final now = DateTime.now();
      final id = await addSubscription(
        start: DateTime(now.year, now.month, now.day),
      );

      // Same as ticking "Already paid this period" when adding it.
      await db.subscriptionDao.recordPayment(
        subscriptionId: id,
        localCurrency: 'USD',
        amountMinor: 150000,
        paymentDate: now,
      );

      await expectLater(
        db.subscriptionDao.recordPayment(
          subscriptionId: id,
          localCurrency: 'USD',
          amountMinor: 150000,
          paymentDate: now,
        ),
        throwsStateError,
      );
      expect(await db.transactionDao.getAllTransactions(), hasLength(1));
    });

    test('a paid one-time purchase is completed', () async {
      final id = await addSubscription(cycle: 'once');

      await db.subscriptionDao.recordPayment(
        subscriptionId: id,
        localCurrency: 'USD',
        amountMinor: 150000,
        paymentDate: DateTime(2026, 1, 31),
      );

      final subscription = await db.subscriptionDao.getSubscriptionById(id);
      expect(subscription!.status, 'completed');
      expect(subscription.nextBillingDate, isNull);
    });

    test('removing the latest payment undoes it and its expense', () async {
      final id = await addSubscription(cycle: 'once');

      await db.subscriptionDao.recordPayment(
        subscriptionId: id,
        localCurrency: 'USD',
        amountMinor: 150000,
        paymentDate: DateTime(2026, 1, 31),
      );
      final payment =
          (await db.subscriptionDao.getPaymentsForSubscription(id)).single;

      await db.subscriptionDao.deletePayment(payment.id);

      final subscription = await db.subscriptionDao.getSubscriptionById(id);
      expect(subscription!.status, 'active');
      expect(subscription.nextBillingDate, DateTime(2026, 1, 31));
      expect(await db.transactionDao.getAllTransactions(), isEmpty);
    });

    test('removing an older payment leaves the schedule alone', () async {
      final id = await addSubscription();

      for (final date in [DateTime(2026, 1, 31), DateTime(2026, 2, 28)]) {
        await db.subscriptionDao.recordPayment(
          subscriptionId: id,
          localCurrency: 'USD',
          amountMinor: 150000,
          paymentDate: date,
        );
      }
      final oldest =
          (await db.subscriptionDao.getPaymentsForSubscription(id)).last;

      await db.subscriptionDao.deletePayment(oldest.id);

      final subscription = await db.subscriptionDao.getSubscriptionById(id);
      expect(subscription!.nextBillingDate, DateTime(2026, 3, 31));
      expect(await db.transactionDao.getAllTransactions(), hasLength(1));
    });

    test('deleting a subscription keeps the expenses already recorded',
            () async {
      final id = await addSubscription();
      await db.subscriptionDao.recordPayment(
        subscriptionId: id,
        localCurrency: 'USD',
        amountMinor: 150000,
        paymentDate: DateTime(2026, 1, 31),
      );

      await db.subscriptionDao.deleteSubscription(id);

      expect(await db.subscriptionDao.getAllSubscriptions(), isEmpty);
      expect(await db.subscriptionDao.getPaymentsForSubscription(id), isEmpty);
      expect(await db.transactionDao.getAllTransactions(), hasLength(1));
    });

    test('backups round-trip subscriptions and their payments', () async {
      final id = await addSubscription();
      await db.subscriptionDao.recordPayment(
        subscriptionId: id,
        localCurrency: 'USD',
        amountMinor: 150000,
        paymentDate: DateTime(2026, 1, 31),
      );

      final json = await BackupService(db).exportJson();

      // Two in-memory databases are intentional here.
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      addTearDown(
            () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false,
      );
      final restored = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(restored.close);
      await BackupService(restored).restoreJson(json);

      final subscription =
      await restored.subscriptionDao.getSubscriptionById(id);
      expect(subscription!.name, 'Claude Pro');
      expect(subscription.nextBillingDate, DateTime(2026, 2, 28));
      expect(
        await restored.subscriptionDao.getPaymentsForSubscription(id),
        hasLength(1),
      );
    });

    test('backups made before subscriptions existed still restore', () async {
      const legacy = '''
{
  "app": "Artha",
  "backupVersion": 1,
  "exportedAt": "2026-01-01T00:00:00.000",
  "data": {
    "categories": [],
    "transactions": [],
    "financialSources": [],
    "budgets": [],
    "loans": [],
    "loanPayments": [],
    "appSettings": []
  }
}''';
      await addSubscription();

      await BackupService(db).restoreJson(legacy);

      expect(await db.subscriptionDao.getAllSubscriptions(), isEmpty);
    });
  });

  test('upgrading a v4 database adds the exchange rate columns', () async {
    final dir = await Directory.systemTemp.createTemp('artha_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/artha.sqlite');

    final current = AppDatabase.forTesting(NativeDatabase(file));
    for (final column in [
      'original_amount_minor',
      'original_currency',
      'exchange_rate',
    ]) {
      await current.customStatement(
        'ALTER TABLE subscription_payments DROP COLUMN $column',
      );
    }
    await current.customStatement('PRAGMA user_version = 4');
    await current.close();

    final upgraded = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(upgraded.close);

    final now = DateTime.now();
    final id = await upgraded.subscriptionDao.insertSubscription(
      SubscriptionsCompanion.insert(
        name: 'Netflix',
        amountMinor: 1549,
        startDate: DateTime(2026, 1, 1),
        nextBillingDate: Value(DateTime(2026, 1, 1)),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await upgraded.subscriptionDao.recordPayment(
      subscriptionId: id,
      localCurrency: 'NPR',
      exchangeRate: 150,
      amountMinor: 1549,
      paymentDate: DateTime(2026, 1, 1),
    );

    final payment =
        (await upgraded.subscriptionDao.getPaymentsForSubscription(id)).single;
    expect(payment.exchangeRate, 150);
    expect(payment.amountMinor, 232350);
  });

  group('exchange rates', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
    tearDown(() async => db.close());

    ExchangeRates rates({DateTime? fetchedAt, double npr = 152.24}) {
      return ExchangeRates(
        perUsd: {'USD': 1, 'NPR': npr, 'EUR': 0.92},
        updatedAt: DateTime(2026, 10, 26),
        fetchedAt: fetchedAt ?? DateTime.now(),
      );
    }

    test('converts through the dollar', () {
      final r = rates();

      expect(r.rate('USD', 'NPR'), 152.24);
      expect(r.rate('EUR', 'NPR'), closeTo(165.478, 0.001));
      expect(r.convertMinor(1549, 'USD', 'NPR'), 235820);
      expect(r.rate('USD', 'XYZ'), isNull);
    });

    test('parses the open.er-api.com response', () {
      const body = '{"result":"success","base_code":"USD",'
          '"time_last_update_unix":1792972951,'
          '"rates":{"USD":1,"NPR":152.244677,"INR":95.1}}';

      final parsed = parseOpenErApiRates(body, fetchedAt: DateTime(2026));

      expect(parsed.rate('USD', 'NPR'), 152.244677);
      expect(parsed.updatedAt.year, 2026);
      expect(
            () => parseOpenErApiRates('{"result":"error"}', fetchedAt: DateTime(2026)),
        throwsFormatException,
      );
    });

    test('uses recent cached rates without downloading', () async {
      var downloads = 0;
      final repository = ExchangeRateRepository(
        db.appSettingsDao,
        fetch: () async {
          downloads++;
          return rates();
        },
      );

      await repository.load();
      final second = await repository.load();

      expect(downloads, 1);
      expect(second!.rate('USD', 'NPR'), 152.24);
    });

    test('refreshes old rates and falls back to them offline', () async {
      await db.appSettingsDao.setValue(
        ExchangeRateRepository.cacheKey,
        rates(
          fetchedAt: DateTime.now().subtract(const Duration(days: 2)),
          npr: 150,
        ).toJson(),
      );

      final online = ExchangeRateRepository(
        db.appSettingsDao,
        fetch: () async => rates(npr: 153),
      );
      expect((await online.load())!.rate('USD', 'NPR'), 153);

      await db.appSettingsDao.setValue(
        ExchangeRateRepository.cacheKey,
        rates(
          fetchedAt: DateTime.now().subtract(const Duration(days: 2)),
          npr: 150,
        ).toJson(),
      );
      final offline = ExchangeRateRepository(
        db.appSettingsDao,
        fetch: () async => throw const SocketException('offline'),
      );
      final fallback = await offline.load();
      expect(fallback!.rate('USD', 'NPR'), 150);
      expect(fallback.isStale, isTrue);

      await db.appSettingsDao.deleteSetting(ExchangeRateRepository.cacheKey);
      expect(await offline.load(), isNull);
    });
  });

  test('upgrading a v3 database adds the subscription tables', () async {
    final dir = await Directory.systemTemp.createTemp('artha_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/artha.sqlite');

    // Build a current database, then strip it back to the v3 schema.
    final current = AppDatabase.forTesting(NativeDatabase(file));
    await current.customStatement('DROP TABLE subscription_payments');
    await current.customStatement('DROP TABLE subscriptions');
    await current.customStatement('PRAGMA user_version = 3');
    await current.close();

    final upgraded = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(upgraded.close);

    expect(await upgraded.subscriptionDao.getAllSubscriptions(), isEmpty);
    expect(
      await upgraded.subscriptionDao.getPaymentsForSubscription(1),
      isEmpty,
    );
  });

  group('SubscriptionsPage', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
    tearDown(() async => db.close());

    Widget app() {
      return ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          exchangeRateFetcherProvider.overrideWithValue(
                () async => ExchangeRates(
              perUsd: const {'USD': 1, 'NPR': 152.24},
              updatedAt: DateTime(2026, 10, 26),
              fetchedAt: DateTime.now(),
            ),
          ),
        ],
        child: MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F766E),
            ),
          ),
          builder: (context, child) => M3ETheme(
            data: M3EThemeData.fromMaterial(Theme.of(context)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: const SubscriptionsPage(),
        ),
      );
    }

    testWidgets('shows an empty state with no subscriptions', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('No subscriptions yet'), findsOneWidget);
      expect(find.text('Monthly cost'), findsOneWidget);
    });

    testWidgets('lists saved subscriptions with their monthly cost',
            (tester) async {
      final now = DateTime.now();
      final next = DateTime(now.year, now.month, now.day + 3);

      await tester.runAsync(() async {
        await db.subscriptionDao.insertSubscription(
          SubscriptionsCompanion.insert(
            name: 'Netflix',
            iconKey: const Value('streaming'),
            amountMinor: 120000, // $1,200.00 a year
            billingCycle: const Value('yearly'),
            startDate: next,
            nextBillingDate: Value(next),
            createdAt: now,
            updatedAt: now,
          ),
        );
      });

      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Netflix'), findsOneWidget);
      expect(find.textContaining('Due in 3 days'), findsOneWidget);
      // Priced in dollars, with today's NPR equivalent underneath.
      expect(find.textContaining(r'$1,200.00'), findsWidgets);
      expect(find.text('≈ NPR 182,688.00'), findsOneWidget);
      // $100 a month at 152.24 is NPR 15,224.00.
      expect(find.text('NPR 15,224.00'), findsOneWidget);
      expect(find.text('1 USD = NPR 152.24'), findsOneWidget);

      await tester.tap(find.text('One-time'));
      await tester.pumpAndSettle();
      expect(find.text('Netflix'), findsNothing);
      expect(find.text('No one-time purchases'), findsOneWidget);
    });
  });
}
