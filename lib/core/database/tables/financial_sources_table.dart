
import 'package:drift/drift.dart';

class FinancialSources extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();
  
  TextColumn get senderId => text().nullable().unique()();

  TextColumn get type => text()();

  TextColumn get logoPath => text().nullable()();

  TextColumn get parserId => text().nullable()();

  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();
}
