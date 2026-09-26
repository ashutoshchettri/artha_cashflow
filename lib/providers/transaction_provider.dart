import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';

final allTransactionsProvider =
FutureProvider<List<Transaction>>((ref) {
  final dao = ref.watch(transactionDaoProvider);

  return dao.getAllTransactions();
});

final recentTransactionsProvider =
FutureProvider<List<Transaction>>((ref) {
  final dao = ref.watch(transactionDaoProvider);

  return dao.getRecentTransactions();
});