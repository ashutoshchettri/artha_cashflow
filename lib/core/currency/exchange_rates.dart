import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../database/daos/app_settings_dao.dart';

/// A table of exchange rates quoted against the US dollar.
@immutable
class ExchangeRates {
  /// Units of each currency that one US dollar buys, keyed by ISO code.
  final Map<String, double> perUsd;

  /// When the provider last published these rates.
  final DateTime updatedAt;

  /// When this device last downloaded them.
  final DateTime fetchedAt;

  /// True when a refresh failed and these are the last rates saved offline.
  final bool isStale;

  const ExchangeRates({
    required this.perUsd,
    required this.updatedAt,
    required this.fetchedAt,
    this.isStale = false,
  });

  /// How many units of [to] one unit of [from] buys, or null when either
  /// currency is missing from the table.
  double? rate(String from, String to) {
    if (from == to) return 1;

    final fromPerUsd = perUsd[from];
    final toPerUsd = perUsd[to];
    if (fromPerUsd == null || toPerUsd == null || fromPerUsd == 0) {
      return null;
    }

    return toPerUsd / fromPerUsd;
  }

  /// Converts [amountMinor] from [from] to [to], or null when no rate is
  /// known.
  int? convertMinor(int amountMinor, String from, String to) {
    final r = rate(from, to);
    return r == null ? null : (amountMinor * r).round();
  }

  ExchangeRates markStale() => ExchangeRates(
    perUsd: perUsd,
    updatedAt: updatedAt,
    fetchedAt: fetchedAt,
    isStale: true,
  );

  String toJson() => jsonEncode({
    'perUsd': perUsd,
    'updatedAt': updatedAt.toIso8601String(),
    'fetchedAt': fetchedAt.toIso8601String(),
  });

  static ExchangeRates? fromJson(String? json) {
    if (json == null) return null;

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return ExchangeRates(
        perUsd: (map['perUsd'] as Map<String, dynamic>).map(
              (code, value) => MapEntry(code, (value as num).toDouble()),
        ),
        updatedAt: DateTime.parse(map['updatedAt'] as String),
        fetchedAt: DateTime.parse(map['fetchedAt'] as String),
      );
    } catch (_) {
      // A corrupt cache is treated as no cache.
      return null;
    }
  }
}

/// Downloads the latest US dollar rates. Swapped out in tests.
typedef ExchangeRateFetcher = Future<ExchangeRates> Function();

/// Free, key-less daily rates (ExchangeRate-API's open endpoint). It covers
/// NPR and updates once a day, which is as often as the rates are needed.
const _ratesUrl = 'https://open.er-api.com/v6/latest/USD';

Future<ExchangeRates> fetchUsdRates() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);

  try {
    final request = await client.getUrl(Uri.parse(_ratesUrl));
    final response = await request.close().timeout(
      const Duration(seconds: 15),
    );

    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Rates request failed (${response.statusCode}).');
    }

    final body = await response.transform(utf8.decoder).join();
    return parseOpenErApiRates(body, fetchedAt: DateTime.now());
  } finally {
    client.close(force: true);
  }
}

/// Parses an `open.er-api.com/v6/latest/USD` response.
ExchangeRates parseOpenErApiRates(String body, {required DateTime fetchedAt}) {
  final map = jsonDecode(body) as Map<String, dynamic>;

  if (map['result'] != 'success' || map['base_code'] != 'USD') {
    throw const FormatException('Unexpected exchange rate response.');
  }

  final rates = (map['rates'] as Map<String, dynamic>).map(
        (code, value) => MapEntry(code, (value as num).toDouble()),
  );
  final updatedUnix = map['time_last_update_unix'];

  return ExchangeRates(
    perUsd: rates,
    updatedAt: updatedUnix is int
        ? DateTime.fromMillisecondsSinceEpoch(updatedUnix * 1000)
        : fetchedAt,
    fetchedAt: fetchedAt,
  );
}

/// Keeps a copy of the latest rates in app settings so conversions keep
/// working offline, and refreshes it at most every [maxAge].
class ExchangeRateRepository {
  static const cacheKey = 'exchange_rates_usd';
  static const maxAge = Duration(hours: 6);

  final AppSettingsDao settings;
  final ExchangeRateFetcher fetch;

  ExchangeRateRepository(this.settings, {this.fetch = fetchUsdRates});

  /// The freshest rates available: the cached copy while it is recent,
  /// otherwise a new download, falling back to the stale cached copy when
  /// the device is offline. Null only if rates were never downloaded.
  Future<ExchangeRates?> load({bool forceRefresh = false}) async {
    final cached = ExchangeRates.fromJson(await settings.getValue(cacheKey));

    final fresh = cached != null &&
        DateTime.now().difference(cached.fetchedAt) < maxAge;
    if (fresh && !forceRefresh) return cached;

    try {
      final rates = await fetch();
      await settings.setValue(cacheKey, rates.toJson());
      return rates;
    } catch (e) {
      debugPrint('Exchange rate refresh failed: $e');
      return cached?.markStale();
    }
  }
}
