import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';

final allFinancialSourcesProvider =
FutureProvider<List<FinancialSource>>((ref) {
  final dao = ref.watch(financialSourceDaoProvider);

  return dao.getAllSources();
});

final activeFinancialSourcesProvider =
FutureProvider<List<FinancialSource>>((ref) {
  final dao = ref.watch(financialSourceDaoProvider);

  return dao.getActiveSources();
});

final bankSourcesProvider =
FutureProvider<List<FinancialSource>>((ref) {
  final dao = ref.watch(financialSourceDaoProvider);

  return dao.getSourcesByType('bank');
});

final walletSourcesProvider =
FutureProvider<List<FinancialSource>>((ref) {
  final dao = ref.watch(financialSourceDaoProvider);

  return dao.getSourcesByType('wallet');
});

final otherFinancialSourcesProvider =
FutureProvider<List<FinancialSource>>((ref) {
  final dao = ref.watch(financialSourceDaoProvider);

  return dao.getSourcesByType('other');
});

final financialSourceByIdProvider =
FutureProvider.family<FinancialSource?, int>(
      (ref, sourceId) {
    final dao = ref.watch(financialSourceDaoProvider);

    return dao.getSourceById(sourceId);
  },
);

final financialSourceBySenderIdProvider =
FutureProvider.family<FinancialSource?, String>(
      (ref, senderId) {
    final dao = ref.watch(financialSourceDaoProvider);

    return dao.getSourceBySenderId(senderId);
  },
);