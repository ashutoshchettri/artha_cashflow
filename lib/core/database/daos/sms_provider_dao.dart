
import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sms_providers_table.dart';

part 'sms_provider_dao.g.dart';

@DriftAccessor(tables: [SmsProviders])
class SmsProviderDao extends DatabaseAccessor<AppDatabase>
    with _$SmsProviderDaoMixin {
  SmsProviderDao(super.db);

  Future<List<SmsProvider>> getAllProviders() {
    return (select(smsProviders)
      ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.displayName),
      ]))
        .get();
  }

  Future<SmsProvider?> getProviderBySenderId(String senderId) {
    return (select(smsProviders)
      ..where((tbl) => tbl.senderId.equals(senderId)))
        .getSingleOrNull();
  }

  /// Records a sender without overwriting its existing bank assignment.
  Future<SmsProvider> recordProvider({
    required String senderId,
    required String displayName,
    required DateTime now,
  }) async {
    // Fast path: this runs for every SMS received, and a sender seen before
    // almost always has the same name. A plain read avoids a write
    // transaction (and its disk sync) per message.
    final known = await getProviderBySenderId(senderId);
    if (known != null && known.displayName == displayName) return known;

    return transaction(() async {
      final existing = await getProviderBySenderId(senderId);

      if (existing != null) {
        await (update(smsProviders)
          ..where((tbl) => tbl.id.equals(existing.id)))
            .write(
          SmsProvidersCompanion(
            displayName: Value(displayName),
            updatedAt: Value(now),
          ),
        );

        return (await (select(smsProviders)
          ..where((tbl) => tbl.id.equals(existing.id)))
            .getSingle());
      }

      final id = await into(smsProviders).insert(
        SmsProvidersCompanion.insert(
          senderId: senderId,
          displayName: displayName,
          createdAt: now,
          updatedAt: now,
        ),
      );

      return (select(smsProviders)
        ..where((tbl) => tbl.id.equals(id)))
          .getSingle();
    });
  }

  /// Associates a provider with a financial source, or clears the assignment.
  Future<void> assignFinancialSource({
    required int providerId,
    required int? financialSourceId,
  }) {
    return (update(smsProviders)
      ..where((tbl) => tbl.id.equals(providerId)))
        .write(
      SmsProvidersCompanion(
        financialSourceId: Value(financialSourceId),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
