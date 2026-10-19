import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/currency/currency.dart';
import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/features/settings/currency_page.dart';
import 'package:artha_cashflow/providers/currency_provider.dart';
import 'package:artha_cashflow/providers/database_provider.dart';

void main() {
  group('currency model', () {
    test('defaults to the Nepalese Rupee', () {
      expect(defaultCurrency.code, 'NPR');
      expect(currencyFromCode(null), defaultCurrency);
      expect(currencyFromCode('not-a-code'), defaultCurrency);
      expect(currencyFromCode('USD').symbol, '\$');
    });

    test('lists the world currencies without duplicates', () {
      final codes = worldCurrencies.map((c) => c.code).toList();

      expect(codes.toSet().length, codes.length);
      expect(worldCurrencies.length, greaterThan(100));

      for (final code in [
        'NPR',
        'USD',
        'EUR',
        'GBP',
        'JPY',
        'INR',
        'AUD',
        'CAD',
        'CNY',
        'AED',
        'CHF',
        'SGD',
        'ZAR',
        'BRL',
      ]) {
        expect(codes, contains(code), reason: '$code should be available');
      }
    });

    test('formats amounts with the symbol and expected spacing', () {
      expect(formatMoney(123400, defaultCurrency), 'NPR 1,234.00');
      expect(formatMoney(123400, currencyFromCode('USD')), '\$1,234.00');
      expect(formatMoney(123400, currencyFromCode('EUR')), '€1,234.00');
      expect(formatMoney(123400, currencyFromCode('INR')), '₹1,234.00');
      expect(formatMoney(-5000, currencyFromCode('GBP')), '-£50.00');
      expect(formatMoney(0, defaultCurrency), 'NPR 0.00');
    });
  });

  group('currency provider', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
    tearDown(() async => db.close());

    ProviderContainer container() {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      return container;
    }

    test('defaults to NPR', () async {
      final scope = container();

      expect(await scope.read(currencyProvider.future), defaultCurrency);
      expect(scope.read(selectedCurrencyProvider), defaultCurrency);
    });

    test('choosing a currency persists it and survives a restart', () async {
      final scope = container();
      await scope.read(currencyProvider.future);

      final usd = currencyFromCode('USD');
      await scope.read(currencyProvider.notifier).setCurrency(usd);

      expect(scope.read(selectedCurrencyProvider), usd);
      expect(await db.appSettingsDao.getValue('currency_code'), 'USD');

      final restarted = container();
      expect(await restarted.read(currencyProvider.future), usd);
      expect(restarted.read(selectedCurrencyProvider).symbol, '\$');
    });

    test('an unknown stored value falls back to NPR', () async {
      await db.appSettingsDao.setValue('currency_code', 'ZZZ');

      final scope = container();

      expect(await scope.read(currencyProvider.future), defaultCurrency);
    });

    testWidgets('the Currency page picks and persists a currency', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const MaterialApp(home: CurrencyPage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'USD');
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('USD · US Dollar'));
      await tester.pumpAndSettle();

      expect(await db.appSettingsDao.getValue('currency_code'), 'USD');
    });
  });
}
