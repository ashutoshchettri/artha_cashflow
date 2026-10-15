import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/financial_sources_table.dart';

part 'financial_source_dao.g.dart';

@DriftAccessor(tables: [FinancialSources])
class FinancialSourceDao extends DatabaseAccessor<AppDatabase>
    with _$FinancialSourceDaoMixin {
  FinancialSourceDao(super.db);

  Future<List<FinancialSource>> getAllSources() {
    return (select(financialSources)
      ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.name),
      ]))
        .get();
  }

  Future<List<FinancialSource>> getActiveSources() {
    return (select(financialSources)
      ..where((tbl) => tbl.isActive.equals(true))
      ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.name),
      ]))
        .get();
  }

  Future<FinancialSource?> getSourceById(int id) {
    return (select(financialSources)
      ..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<FinancialSource?> getSourceBySenderId(String senderId) {
    return (select(financialSources)
      ..where((tbl) => tbl.senderId.equals(senderId)))
        .getSingleOrNull();
  }

  /// Finds the account linked to an installed app, e.g. a wallet account whose
  /// logo path is `app://com.f1soft.esewa`.
  ///
  /// Limited to one row so a duplicated logo path (two accounts manually
  /// linked to the same app) cannot make every wallet import fail.
  Future<FinancialSource?> getSourceByLogoPath(String logoPath) {
    return (select(financialSources)
      ..where((tbl) => tbl.logoPath.equals(logoPath))
      ..limit(1))
        .getSingleOrNull();
  }

  Future<List<FinancialSource>> getSourcesByType(String type) {
    return (select(financialSources)
      ..where(
            (tbl) =>
        tbl.type.equals(type) &
        tbl.isActive.equals(true),
      )
      ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.name),
      ]))
        .get();
  }

  Future<int> insertSource(
      FinancialSourcesCompanion source,
      ) {
    return into(financialSources).insert(source);
  }

  Future<bool> updateSource(
      FinancialSourcesCompanion source,
      ) {
    return update(financialSources).replace(source);
  }

  Future<void> deactivateSource(int id) {
    return (update(financialSources)
      ..where((tbl) => tbl.id.equals(id)))
        .write(
      const FinancialSourcesCompanion(
        isActive: Value(false),
      ),
    );
  }

  Future<int> deleteSource(int id) {
    return (delete(financialSources)
      ..where((tbl) => tbl.id.equals(id)))
        .go();
  }

  /// Deletes an account and clears the references that pointed at it.
  ///
  /// Transactions keep their history but lose the account association (so they
  /// are no longer tied to a row that no longer exists), and SMS senders that
  /// were mapped to this account become unlinked. The whole thing runs in a
  /// single transaction so a failure cannot leave dangling references behind.
  Future<void> deleteSourceAndUnlink(int id) {
    return transaction(() async {
      await (update(attachedDatabase.smsProviders)
        ..where((tbl) => tbl.financialSourceId.equals(id)))
          .write(
        const SmsProvidersCompanion(
          financialSourceId: Value<int?>(null),
        ),
      );

      await (update(attachedDatabase.transactions)
        ..where((tbl) => tbl.financialSourceId.equals(id)))
          .write(
        const TransactionsCompanion(
          financialSourceId: Value<int?>(null),
        ),
      );

      await (delete(financialSources)
        ..where((tbl) => tbl.id.equals(id)))
          .go();
    });
  }
}
