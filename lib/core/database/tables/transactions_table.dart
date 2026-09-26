import 'package:drift/drift.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get categoryId => integer().nullable()();

  IntColumn get financialSourceId => integer().nullable()();

  TextColumn get type => text()();

  IntColumn get amountMinor => integer()();

  TextColumn get currency =>
      text().withDefault(const Constant('NPR'))();

  TextColumn get merchant => text().nullable()();

  TextColumn get note => text().nullable()();

  DateTimeColumn get transactionDate => dateTime()();

  TextColumn get source =>
      text().withDefault(const Constant('manual'))();

  TextColumn get sourceReference => text().nullable()();

  TextColumn get rawMessage => text().nullable()();

  BoolColumn get isConfirmed =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();
}