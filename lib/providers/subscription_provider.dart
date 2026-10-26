import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/currency/currency.dart';
import '../core/currency/exchange_rates.dart';
import '../core/database/app_database.dart';
import '../core/utils/billing_cycle.dart';
import 'currency_provider.dart';
import 'dao_providers.dart';
import 'exchange_rate_provider.dart';

final allSubscriptionsProvider =
FutureProvider<List<Subscription>>((ref) {
  final dao = ref.watch(subscriptionDaoProvider);

  return dao.getAllSubscriptions();
});

final subscriptionByIdProvider =
FutureProvider.family<Subscription?, int>((ref, subscriptionId) {
  final dao = ref.watch(subscriptionDaoProvider);

  return dao.getSubscriptionById(subscriptionId);
});

final subscriptionPaymentsProvider =
FutureProvider.family<List<SubscriptionPayment>, int>(
      (ref, subscriptionId) {
    final dao = ref.watch(subscriptionDaoProvider);

    return dao.getPaymentsForSubscription(subscriptionId);
  },
);

final subscriptionTotalPaidProvider =
FutureProvider.family<int, int>((ref, subscriptionId) {
  final dao = ref.watch(subscriptionDaoProvider);

  return dao.getTotalPaid(subscriptionId);
});

/// Totals shown in the Subscriptions hero, all in minor units of
/// [currency].
class SubscriptionOverview {
  /// The currency every total is expressed in: the app's currency when
  /// exchange rates are available, otherwise the subscriptions' own
  /// currency (US dollars) so the numbers stay honest offline.
  final Currency currency;

  /// Recurring cost of active subscriptions expressed per month.
  final int monthlyCost;

  /// Recurring cost of active subscriptions expressed per year.
  final int yearlyCost;

  /// Charges due within the next 7 days, overdue ones included.
  final int dueSoonAmount;
  final int dueSoonCount;

  final int overdueCount;
  final int activeCount;

  /// What was actually paid for subscriptions this calendar month, in the
  /// app's currency.
  final int paidThisMonth;

  /// Monthly cost of the dollar-priced subscriptions, in US cents. Null when
  /// there are none.
  final int? monthlyCostUsd;

  /// App-currency units per US dollar, when known.
  final double? usdRate;

  /// The rates used for conversion, when known.
  final ExchangeRates? rates;

  /// True when a subscription could not be converted and was left out.
  final bool incomplete;

  const SubscriptionOverview({
    required this.currency,
    required this.monthlyCost,
    required this.yearlyCost,
    required this.dueSoonAmount,
    required this.dueSoonCount,
    required this.overdueCount,
    required this.activeCount,
    required this.paidThisMonth,
    required this.monthlyCostUsd,
    required this.usdRate,
    required this.rates,
    required this.incomplete,
  });
}

final subscriptionOverviewProvider =
FutureProvider<SubscriptionOverview>((ref) async {
  final dao = ref.watch(subscriptionDaoProvider);
  final local = ref.watch(selectedCurrencyProvider);
  final rates = await ref.watch(exchangeRatesProvider.future);
  final active = await dao.getActiveSubscriptions();

  // Convert into the app's currency when every price can be; otherwise fall
  // back to US dollars if that covers everything.
  bool convertibleTo(String code) => active.every(
        (s) => s.currency == code || rates?.rate(s.currency, code) != null,
  );
  final target = convertibleTo(local.code) || !convertibleTo('USD')
      ? local
      : currencyFromCode('USD');

  int? toTarget(int minor, String from) => from == target.code
      ? minor
      : rates?.convertMinor(minor, from, target.code);

  var monthly = 0;
  var yearly = 0;
  var dueSoonAmount = 0;
  var dueSoonCount = 0;
  var overdueCount = 0;
  int? monthlyUsd;
  var incomplete = false;

  for (final subscription in active) {
    final cycle = BillingCycleX.fromString(subscription.billingCycle);
    final perMonth = monthlyEquivalentMinor(subscription.amountMinor, cycle);

    if (subscription.currency == 'USD') {
      monthlyUsd = (monthlyUsd ?? 0) + perMonth;
    }

    final price = toTarget(subscription.amountMinor, subscription.currency);
    if (price == null) {
      incomplete = true;
      continue;
    }

    monthly += monthlyEquivalentMinor(price, cycle);
    yearly += yearlyEquivalentMinor(price, cycle);

    final next = subscription.nextBillingDate;
    if (next == null) continue;

    final days = daysUntil(next);
    if (days < 0) overdueCount++;
    if (days <= 7) {
      dueSoonCount++;
      dueSoonAmount += price;
    }
  }

  final now = DateTime.now();
  final paidThisMonth = await dao.getPaidBetween(
    DateTime(now.year, now.month),
    DateTime(now.year, now.month + 1),
  );

  return SubscriptionOverview(
    currency: target,
    monthlyCost: monthly,
    yearlyCost: yearly,
    dueSoonAmount: dueSoonAmount,
    dueSoonCount: dueSoonCount,
    overdueCount: overdueCount,
    activeCount: active.length,
    paidThisMonth: paidThisMonth,
    monthlyCostUsd: monthlyUsd,
    usdRate: rates?.rate('USD', local.code),
    rates: rates,
    incomplete: incomplete,
  );
});
