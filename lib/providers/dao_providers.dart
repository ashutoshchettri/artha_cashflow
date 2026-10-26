import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/daos/app_settings_dao.dart';
import '../core/database/daos/budget_dao.dart';
import '../core/database/daos/category_dao.dart';
import '../core/database/daos/financial_source_dao.dart';
import '../core/database/daos/loan_dao.dart';
import '../core/database/daos/loan_payment_dao.dart';
import '../core/database/daos/transaction_dao.dart';
import '../core/database/daos/sms_provider_dao.dart';
import '../core/database/daos/subscription_dao.dart';
import 'database_provider.dart';

final categoryDaoProvider = Provider<CategoryDao>((ref) {
  return ref.watch(databaseProvider).categoryDao;
});

final transactionDaoProvider = Provider<TransactionDao>((ref) {
  return ref.watch(databaseProvider).transactionDao;
});

final financialSourceDaoProvider =
Provider<FinancialSourceDao>((ref) {
  return ref.watch(databaseProvider).financialSourceDao;
});

final budgetDaoProvider = Provider<BudgetDao>((ref) {
  return ref.watch(databaseProvider).budgetDao;
});

final loanDaoProvider = Provider<LoanDao>((ref) {
  return ref.watch(databaseProvider).loanDao;
});

final loanPaymentDaoProvider =
Provider<LoanPaymentDao>((ref) {
  return ref.watch(databaseProvider).loanPaymentDao;
});

final appSettingsDaoProvider =
Provider<AppSettingsDao>((ref) {
  return ref.watch(databaseProvider).appSettingsDao;
});

final smsProviderDaoProvider = Provider<SmsProviderDao>((ref) {
  return ref.watch(databaseProvider).smsProviderDao;
});

final subscriptionDaoProvider = Provider<SubscriptionDao>((ref) {
  return ref.watch(databaseProvider).subscriptionDao;
});
