import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'currency_provider.dart';
import 'dao_providers.dart';
import 'subscription_provider.dart';
import 'transaction_controller.dart';

final subscriptionControllerProvider =
Provider<SubscriptionController>((ref) {
  return SubscriptionController(ref);
});

class SubscriptionController {
  final Ref ref;

  SubscriptionController(this.ref);

  Future<int> addSubscription(
      SubscriptionsCompanion subscription,
      ) async {
    final dao = ref.read(subscriptionDaoProvider);

    final id = await dao.insertSubscription(subscription);

    _invalidateSubscriptions();

    return id;
  }

  Future<void> updateSubscription(
      SubscriptionsCompanion subscription,
      ) async {
    final dao = ref.read(subscriptionDaoProvider);

    await dao.updateSubscription(subscription);

    _invalidateSubscriptions();
    _invalidateDetails(subscription.id.value);
  }

  Future<void> pause(int id) => _setStatus(id, 'paused');

  Future<void> resume(int id) => _setStatus(id, 'active');

  Future<void> cancel(int id) => _setStatus(id, 'cancelled');

  Future<void> deleteSubscription(int id) async {
    final dao = ref.read(subscriptionDaoProvider);

    await dao.deleteSubscription(id);

    _invalidateSubscriptions();
    _invalidateDetails(id);
  }

  /// Records a payment for the current billing period and adds the matching
  /// expense transaction, converted to the app's currency at
  /// [exchangeRate].
  Future<int> recordPayment({
    required int subscriptionId,
    required int amountMinor,
    required DateTime paymentDate,
    double exchangeRate = 1,
  }) async {
    final dao = ref.read(subscriptionDaoProvider);

    final transactionId = await dao.recordPayment(
      subscriptionId: subscriptionId,
      amountMinor: amountMinor,
      paymentDate: paymentDate,
      localCurrency: ref.read(selectedCurrencyProvider).code,
      exchangeRate: exchangeRate,
    );

    _invalidateSubscriptions();
    _invalidateDetails(subscriptionId);
    ref.read(transactionControllerProvider).refreshTransactionProviders();

    return transactionId;
  }

  Future<void> deletePayment({
    required int paymentId,
    required int subscriptionId,
  }) async {
    final dao = ref.read(subscriptionDaoProvider);

    await dao.deletePayment(paymentId);

    _invalidateSubscriptions();
    _invalidateDetails(subscriptionId);
    ref.read(transactionControllerProvider).refreshTransactionProviders();
  }

  Future<void> _setStatus(int id, String status) async {
    final dao = ref.read(subscriptionDaoProvider);

    await dao.setStatus(id, status);

    _invalidateSubscriptions();
    _invalidateDetails(id);
  }

  void _invalidateSubscriptions() {
    ref.invalidate(allSubscriptionsProvider);
    ref.invalidate(subscriptionOverviewProvider);
  }

  void _invalidateDetails(int id) {
    ref.invalidate(subscriptionByIdProvider(id));
    ref.invalidate(subscriptionPaymentsProvider(id));
    ref.invalidate(subscriptionTotalPaidProvider(id));
  }
}
