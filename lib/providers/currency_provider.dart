import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/currency/currency.dart';
import 'dao_providers.dart';

const _currencySettingKey = 'currency_code';

/// The currency amounts are labelled with across the app.
final currencyProvider =
    AsyncNotifierProvider<CurrencyNotifier, Currency>(CurrencyNotifier.new);

class CurrencyNotifier extends AsyncNotifier<Currency> {
  @override
  Future<Currency> build() async {
    final dao = ref.read(appSettingsDaoProvider);
    final value = await dao.getValue(_currencySettingKey);

    return currencyFromCode(value);
  }

  Future<void> setCurrency(Currency currency) async {
    // Update the UI immediately.
    state = AsyncData(currency);

    try {
      final dao = ref.read(appSettingsDaoProvider);

      await dao.setValue(
        _currencySettingKey,
        currency.code,
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_currencySettingKey, currency.code);
    } catch (e, stackTrace) {
      // Reload the previously stored value if saving fails.
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }
}

/// The selected currency, defaulting to [defaultCurrency] while the stored
/// choice is still being read.
///
/// A plain [Provider] rather than an `AsyncValue` so money-formatting widgets
/// do not each have to unwrap a loading state.
final selectedCurrencyProvider = Provider<Currency>((ref) {
  return ref.watch(currencyProvider).value ?? defaultCurrency;
});
