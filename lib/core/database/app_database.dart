import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'daos/category_dao.dart';
import 'daos/transaction_dao.dart';
import 'daos/financial_source_dao.dart';
import 'daos/budget_dao.dart';
import 'daos/loan_dao.dart';
import 'daos/app_settings_dao.dart';
import 'daos/loan_payment_dao.dart';
import 'tables/app_settings_table.dart';
import 'tables/budgets_table.dart';
import 'tables/categories_table.dart';
import 'tables/financial_sources_table.dart';
import 'tables/loan_payments_table.dart';
import 'tables/loans_table.dart';
import 'tables/transactions_table.dart';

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
  ],
  daos: [
    CategoryDao,
    TransactionDao,
    FinancialSourceDao,
    BudgetDao,
    LoanDao,
    LoanPaymentDao,
    AppSettingsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

QueryExecutor _openConnection() {
  return driftDatabase(
    name: 'artha_database',
  );
}