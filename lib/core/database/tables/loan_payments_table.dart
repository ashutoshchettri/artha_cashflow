import 'package:drift/drift.dart';

class LoanPayments extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get loanId => integer()();

  IntColumn get amountMinor => integer()();

  DateTimeColumn get paymentDate => dateTime()();

  TextColumn get note => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
}