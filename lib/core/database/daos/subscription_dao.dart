import 'package:drift/drift.dart';

import '../../utils/billing_cycle.dart';
import '../app_database.dart';
import '../tables/subscription_payments_table.dart';
import '../tables/subscriptions_table.dart';
import '../tables/transactions_table.dart';

part 'subscription_dao.g.dart';

@DriftAccessor(
  tables: [
    Subscriptions,
    SubscriptionPayments,
    Transactions,
  ],
)
class SubscriptionDao extends DatabaseAccessor<AppDatabase>
    with _$SubscriptionDaoMixin {
  SubscriptionDao(super.db);

  Future<List<Subscription>> getAllSubscriptions() {
    return (select(subscriptions)
      ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.nextBillingDate),
            (tbl) => OrderingTerm.asc(tbl.name),
      ]))
        .get();
  }

  Future<List<Subscription>> getActiveSubscriptions() {
    return (select(subscriptions)
      ..where((tbl) => tbl.status.equals('active'))
      ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.nextBillingDate),
      ]))
        .get();
  }

  Future<Subscription?> getSubscriptionById(int id) {
    return (select(subscriptions)
      ..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insertSubscription(
      SubscriptionsCompanion subscription,
      ) {
    return into(subscriptions).insert(subscription);
  }

  Future<bool> updateSubscription(
      SubscriptionsCompanion subscription,
      ) {
    return update(subscriptions).replace(subscription);
  }

  Future<void> setStatus(int id, String status) {
    return (update(subscriptions)
      ..where((tbl) => tbl.id.equals(id)))
        .write(
      SubscriptionsCompanion(
        status: Value(status),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Deletes the subscription and its payment records. The expense
  /// transactions already recorded are kept — that money was really spent.
  Future<void> deleteSubscription(int id) {
    return transaction(() async {
      await (delete(subscriptionPayments)
        ..where((tbl) => tbl.subscriptionId.equals(id)))
          .go();
      await (delete(subscriptions)
        ..where((tbl) => tbl.id.equals(id)))
          .go();
    });
  }

  Future<List<SubscriptionPayment>> getPaymentsForSubscription(
      int subscriptionId,
      ) {
    return (select(subscriptionPayments)
      ..where((tbl) => tbl.subscriptionId.equals(subscriptionId))
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.paymentDate),
            (tbl) => OrderingTerm.desc(tbl.id),
      ]))
        .get();
  }

  Future<int> getTotalPaid(int subscriptionId) async {
    final query = selectOnly(subscriptionPayments)
      ..addColumns([subscriptionPayments.amountMinor.sum()])
      ..where(subscriptionPayments.subscriptionId.equals(subscriptionId));

    final result = await query.getSingle();

    return result.read(subscriptionPayments.amountMinor.sum()) ?? 0;
  }

  /// Sum of all subscription payments made in `[start, end)`.
  Future<int> getPaidBetween(DateTime start, DateTime end) async {
    final query = selectOnly(subscriptionPayments)
      ..addColumns([subscriptionPayments.amountMinor.sum()])
      ..where(
        subscriptionPayments.paymentDate.isBiggerOrEqualValue(start) &
        subscriptionPayments.paymentDate.isSmallerThanValue(end),
      );

    final result = await query.getSingle();

    return result.read(subscriptionPayments.amountMinor.sum()) ?? 0;
  }

  /// Records a payment for the billing period due on the subscription's
  /// next billing date: adds an expense transaction, logs the payment and
  /// moves the next billing date forward (or completes a one-time purchase).
  ///
  /// [amountMinor] is the price in the subscription's own currency. It is
  /// converted to [localCurrency] with [exchangeRate] (units of
  /// [localCurrency] per unit of the subscription's currency) for the
  /// expense. Throws a [StateError] if the period is already paid, i.e. the
  /// next charge is more than [kPayAheadDays] away.
  ///
  /// Returns the id of the expense transaction.
  Future<int> recordPayment({
    required int subscriptionId,
    required int amountMinor,
    required DateTime paymentDate,
    required String localCurrency,
    double exchangeRate = 1,
  }) {
    return transaction(() async {
      final subscription = await getSubscriptionById(subscriptionId);
      if (subscription == null) {
        throw StateError('Subscription $subscriptionId no longer exists.');
      }
      if (!canRecordPayment(subscription.nextBillingDate)) {
        throw StateError(
          '${subscription.name} is already paid for this period.',
        );
      }

      final now = DateTime.now();
      final cycle = BillingCycleX.fromString(subscription.billingCycle);
      final periodDate = subscription.nextBillingDate!;

      final converted = subscription.currency != localCurrency;
      final rate = converted ? exchangeRate : 1.0;
      final localMinor = (amountMinor * rate).round();
      final kind = cycle.isRecurring
          ? '${cycle.label} subscription'
          : 'One-time purchase';
      final original = (amountMinor / 100).toStringAsFixed(2);

      final transactionId = await into(transactions).insert(
        TransactionsCompanion.insert(
          categoryId: Value(subscription.categoryId),
          financialSourceId: Value(subscription.financialSourceId),
          type: 'expense',
          amountMinor: localMinor,
          currency: Value(localCurrency),
          merchant: Value(subscription.name),
          note: Value(
            converted
                ? '$kind · ${subscription.currency} $original '
                '@ ${rate.toStringAsFixed(2)}'
                : kind,
          ),
          transactionDate: paymentDate,
          source: const Value('subscription'),
          sourceReference: Value('subscription:$subscriptionId'),
          isConfirmed: const Value(true),
          createdAt: now,
          updatedAt: now,
        ),
      );

      await into(subscriptionPayments).insert(
        SubscriptionPaymentsCompanion.insert(
          subscriptionId: subscriptionId,
          transactionId: Value(transactionId),
          amountMinor: localMinor,
          originalAmountMinor: Value(converted ? amountMinor : null),
          originalCurrency: Value(converted ? subscription.currency : null),
          exchangeRate: Value(converted ? rate : null),
          periodDate: periodDate,
          paymentDate: paymentDate,
          createdAt: now,
        ),
      );

      final next = advanceBillingDate(
        periodDate,
        cycle,
        anchorDay: billingAnchorDay(subscription.startDate, periodDate),
      );

      await (update(subscriptions)
        ..where((tbl) => tbl.id.equals(subscriptionId)))
          .write(
        SubscriptionsCompanion(
          nextBillingDate: Value(next),
          status: next == null
              ? const Value('completed')
              : Value(subscription.status),
          updatedAt: Value(now),
        ),
      );

      return transactionId;
    });
  }

  /// Undoes a payment: removes its expense transaction and, if it covered
  /// an earlier period than the current next billing date, moves the
  /// subscription back to that period.
  Future<void> deletePayment(int paymentId) {
    return transaction(() async {
      final payment = await (select(subscriptionPayments)
        ..where((tbl) => tbl.id.equals(paymentId)))
          .getSingleOrNull();
      if (payment == null) return;

      if (payment.transactionId != null) {
        await (delete(transactions)
          ..where((tbl) => tbl.id.equals(payment.transactionId!)))
            .go();
      }

      await (delete(subscriptionPayments)
        ..where((tbl) => tbl.id.equals(paymentId)))
          .go();

      final subscription = await getSubscriptionById(payment.subscriptionId);
      if (subscription == null) return;

      // Only the most recent period can be reopened; removing an older
      // payment while later ones remain leaves the schedule alone.
      final laterPayment = await (select(subscriptionPayments)
        ..where(
              (tbl) =>
          tbl.subscriptionId.equals(subscription.id) &
          tbl.periodDate.isBiggerOrEqualValue(payment.periodDate),
        )
        ..limit(1))
          .getSingleOrNull();
      if (laterPayment != null) return;

      final next = subscription.nextBillingDate;
      final rollBack = next == null || payment.periodDate.isBefore(next);
      if (!rollBack) return;

      await (update(subscriptions)
        ..where((tbl) => tbl.id.equals(subscription.id)))
          .write(
        SubscriptionsCompanion(
          nextBillingDate: Value(payment.periodDate),
          status: subscription.status == 'completed'
              ? const Value('active')
              : Value(subscription.status),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }
}
