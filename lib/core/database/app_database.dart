
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/category_dao.dart';
import 'daos/transaction_dao.dart';
import 'daos/financial_source_dao.dart';
import 'daos/budget_dao.dart';
import 'daos/loan_dao.dart';
import 'daos/app_settings_dao.dart';
import 'daos/loan_payment_dao.dart';
import 'daos/sms_provider_dao.dart';
import 'daos/subscription_dao.dart';

import 'tables/app_settings_table.dart';
import 'tables/budgets_table.dart';
import 'tables/categories_table.dart';
import 'tables/financial_sources_table.dart';
import 'tables/loan_payments_table.dart';
import 'tables/loans_table.dart';
import 'tables/transactions_table.dart';
import 'tables/sms_providers_table.dart';
import 'tables/subscription_payments_table.dart';
import 'tables/subscriptions_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Categories,
    Transactions,
    FinancialSources,
    Budgets,
    Loans,
    LoanPayments,
    AppSettings,
    SmsProviders,
    Subscriptions,
    SubscriptionPayments,
  ],
  daos: [
    CategoryDao,
    TransactionDao,
    FinancialSourceDao,
    BudgetDao,
    LoanDao,
    LoanPaymentDao,
    AppSettingsDao,
    SmsProviderDao,
    SubscriptionDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Indexes that mirror the access patterns of the transaction DAO. Without
  /// them every home/insights query and each incoming-message de-dup check
  /// does a full table scan of a table that only ever grows — that CPU shows
  /// up as jank, heat and battery drain as the transaction history builds up:
  ///
  /// - `transaction_date`: range queries and the descending list sort.
  /// - `(type, transaction_date)`: expense/income totals and per-category sums.
  /// - `(amount_minor, type, transaction_date)`: the transfer-counterpart
  ///   lookup matching an amount within a time window.
  /// - `source_reference`: the de-dup check on every imported SMS/notification.
  static const _transactionsIndexes = [
    'CREATE INDEX IF NOT EXISTS idx_transactions_date '
        'ON transactions (transaction_date)',
    'CREATE INDEX IF NOT EXISTS idx_transactions_type_date '
        'ON transactions (type, transaction_date)',
    'CREATE INDEX IF NOT EXISTS idx_transactions_amount_type_date '
        'ON transactions (amount_minor, type, transaction_date)',
    'CREATE INDEX IF NOT EXISTS idx_transactions_source_reference '
        'ON transactions (source_reference)',
  ];

  AppDatabase() : super(_openConnection());

  /// Creates a database backed by [executor]. Used by tests to run against
  /// an in-memory SQLite database.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();

      for (final sql in _transactionsIndexes) {
        await customStatement(sql);
      }
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Rebuild financial_sources to allow a nullable sender_id.
        await customStatement(
          'ALTER TABLE financial_sources '
              'RENAME TO financial_sources_old',
        );

        await customStatement('''
              CREATE TABLE financial_sources (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                sender_id TEXT NULL UNIQUE,
                type TEXT NOT NULL,
                logo_path TEXT NULL,
                parser_id TEXT NULL,
                is_active INTEGER NOT NULL DEFAULT 1,
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
              )
            ''');

        // Preserve existing financial source records.
        await customStatement('''
              INSERT INTO financial_sources (
                id,
                name,
                sender_id,
                type,
                logo_path,
                parser_id,
                is_active,
                created_at,
                updated_at
              )
              SELECT
                id,
                name,
                sender_id,
                type,
                logo_path,
                parser_id,
                is_active,
                created_at,
                updated_at
              FROM financial_sources_old
            ''');

        await customStatement(
          'DROP TABLE financial_sources_old',
        );

        await m.createTable(smsProviders);
      }

      // v2 databases predate the transaction indexes.
      if (from < 3) {
        for (final sql in _transactionsIndexes) {
          await customStatement(sql);
        }
      }

      // v4 adds subscriptions and their payment history.
      if (from < 4) {
        await m.createTable(subscriptions);
        await m.createTable(subscriptionPayments);
      }

      // v5 records the dollar price and exchange rate behind each payment.
      // Tables created just above already have these columns.
      if (from == 4) {
        await m.addColumn(
          subscriptionPayments,
          subscriptionPayments.originalAmountMinor,
        );
        await m.addColumn(
          subscriptionPayments,
          subscriptionPayments.originalCurrency,
        );
        await m.addColumn(
          subscriptionPayments,
          subscriptionPayments.exchangeRate,
        );
      }
    },
  );
}

QueryExecutor _openConnection() {
  return driftDatabase(
    name: 'artha_database',
  );
}
