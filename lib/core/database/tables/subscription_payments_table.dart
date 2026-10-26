import 'package:drift/drift.dart';

class SubscriptionPayments extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get subscriptionId => integer()();

  /// The expense transaction recorded for this payment.
  IntColumn get transactionId => integer().nullable()();

  /// What was charged in the app's currency — the expense amount.
  IntColumn get amountMinor => integer()();

  /// The price in the subscription's own currency (e.g. US dollars) when it
  /// differs from the app's currency.
  IntColumn get originalAmountMinor => integer().nullable()();

  TextColumn get originalCurrency => text().nullable()();

  /// Units of the app's currency per unit of [originalCurrency] used to
  /// convert this payment.
  RealColumn get exchangeRate => real().nullable()();

  /// The billing date this payment covered.
  DateTimeColumn get periodDate => dateTime()();

  DateTimeColumn get paymentDate => dateTime()();

  DateTimeColumn get createdAt => dateTime()();
}
