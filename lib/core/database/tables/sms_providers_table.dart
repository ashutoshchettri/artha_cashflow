
import 'package:drift/drift.dart';

import 'financial_sources_table.dart';

class SmsProviders extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get senderId => text().unique()();

  TextColumn get displayName => text()();

  IntColumn get financialSourceId =>
      integer().nullable().references(FinancialSources, #id)();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();
}
