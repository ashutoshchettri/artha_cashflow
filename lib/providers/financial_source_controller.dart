import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';
import 'financial_source_provider.dart';

final financialSourceControllerProvider =
Provider<FinancialSourceController>((ref) {
  return FinancialSourceController(ref);
});

class FinancialSourceController {
  final Ref ref;

  FinancialSourceController(this.ref);

  Future<int> addFinancialSource(
      FinancialSourcesCompanion source,
      ) async {
    final dao = ref.read(financialSourceDaoProvider);

    final id = await dao.insertSource(source);

    _invalidateSources();

    return id;
  }

  Future<void> updateFinancialSource(
      FinancialSourcesCompanion source,
      ) async {
    final dao = ref.read(financialSourceDaoProvider);

    await dao.updateSource(source);

    _invalidateSources();
  }

  Future<void> deactivateFinancialSource(int id) async {
    final dao = ref.read(financialSourceDaoProvider);

    await dao.deactivateSource(id);

    _invalidateSources();
    ref.invalidate(financialSourceByIdProvider(id));
  }

  /// Deletes an account and unlinks the transactions and SMS senders that
  /// referenced it, so no dangling foreign keys are left behind.
  Future<void> deleteFinancialSource(int id) async {
    final dao = ref.read(financialSourceDaoProvider);

    await dao.deleteSourceAndUnlink(id);

    _invalidateSources();
    ref.invalidate(financialSourceByIdProvider(id));
  }

  void _invalidateSources() {
    ref.invalidate(allFinancialSourcesProvider);
    ref.invalidate(activeFinancialSourcesProvider);
    ref.invalidate(bankSourcesProvider);
    ref.invalidate(walletSourcesProvider);
    ref.invalidate(otherFinancialSourcesProvider);
  }
}