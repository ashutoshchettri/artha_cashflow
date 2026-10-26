import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/currency/exchange_rates.dart';
import 'dao_providers.dart';

/// How rates are downloaded. Overridden in tests so they never hit the
/// network.
final exchangeRateFetcherProvider = Provider<ExchangeRateFetcher>((ref) {
  return fetchUsdRates;
});

final exchangeRateRepositoryProvider = Provider<ExchangeRateRepository>((ref) {
  return ExchangeRateRepository(
    ref.watch(appSettingsDaoProvider),
    fetch: ref.watch(exchangeRateFetcherProvider),
  );
});

/// The latest US dollar exchange rates, or null if they have never been
/// downloaded (first launch while offline).
final exchangeRatesProvider =
AsyncNotifierProvider<ExchangeRatesNotifier, ExchangeRates?>(
  ExchangeRatesNotifier.new,
);

class ExchangeRatesNotifier extends AsyncNotifier<ExchangeRates?> {
  @override
  Future<ExchangeRates?> build() {
    return ref.watch(exchangeRateRepositoryProvider).load();
  }

  /// Downloads today's rates even if the cached copy is still recent.
  Future<void> refresh() async {
    final repository = ref.read(exchangeRateRepositoryProvider);
    state = AsyncData(await repository.load(forceRefresh: true));
  }
}
