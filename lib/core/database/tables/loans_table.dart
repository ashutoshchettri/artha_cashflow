import 'package:drift/drift.dart';

class Loans extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get personName => text()();

  TextColumn get type => text()();

  IntColumn get principalMinor => integer()();

  TextColumn get currency =>
      text().withDefault(const Constant('NPR'))();

  DateTimeColumn get startDate => dateTime()();

  DateTimeColumn get dueDate => dateTime().nullable()();

  TextColumn get note => text().nullable()();

  TextColumn get status =>
      text().withDefault(const Constant('active'))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();
}