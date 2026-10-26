import 'package:drift/drift.dart';

class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  /// Key into the subscription icon set, e.g. `streaming` or `ai`.
  TextColumn get iconKey => text().nullable()();

  /// Price of one charge, in [currency].
  IntColumn get amountMinor => integer()();

  /// The currency the service bills in. New subscriptions are priced in US
  /// dollars and converted to the app's currency when paid.
  TextColumn get currency =>
      text().withDefault(const Constant('USD'))();

  /// `once`, `weekly`, `monthly`, `quarterly` or `yearly`.
  TextColumn get billingCycle =>
      text().withDefault(const Constant('monthly'))();

  /// The first billing date; its day of the month anchors later renewals.
  DateTimeColumn get startDate => dateTime()();

  /// When the next charge is due. Null once a one-time purchase is paid.
  DateTimeColumn get nextBillingDate => dateTime().nullable()();

  IntColumn get categoryId => integer().nullable()();

  IntColumn get financialSourceId => integer().nullable()();

  TextColumn get note => text().nullable()();

  /// `active`, `paused`, `cancelled` or `completed`.
  TextColumn get status =>
      text().withDefault(const Constant('active'))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();
}
