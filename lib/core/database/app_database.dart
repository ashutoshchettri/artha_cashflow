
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

import 'tables/app_settings_table.dart';
import 'tables/budgets_table.dart';
import 'tables/categories_table.dart';
import 'tables/financial_sources_table.dart';
import 'tables/loan_payments_table.dart';
import 'tables/loans_table.dart';
import 'tables/transactions_table.dart';
import 'tables/sms_providers_table.dart';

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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Creates a database backed by [executor]. Used by tests to run against
  /// an in-memory SQLite database.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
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
    },
  );
}

QueryExecutor _openConnection() {
  return driftDatabase(
    name: 'artha_database',
  );
}
