import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/calendar/nepali_date.dart';
import 'package:artha_cashflow/core/currency/currency.dart';
import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/features/home/widgets/recent_transactions_section.dart';
import 'package:artha_cashflow/features/transactions/widgets/transaction_date_field.dart';
import 'package:artha_cashflow/providers/calendar_provider.dart';
import 'package:artha_cashflow/providers/currency_provider.dart';
import 'package:artha_cashflow/providers/home_provider.dart';

Transaction _transaction({
  required int id,
  required String type,
  required DateTime date,
}) {
  return Transaction(
    id: id,
    categoryId: null,
    financialSourceId: null,
    type: type,
    amountMinor: 10000,
    currency: 'NPR',
    merchant: 'Merchant $id',
    note: null,
    transactionDate: date,
    source: 'manual',
    sourceReference: null,
    rawMessage: null,
    isConfirmed: true,
    createdAt: date,
    updatedAt: date,
  );
}

Widget _withBs(Widget child, {required bool showBs}) {
  return ProviderScope(
    overrides: [
      showBsDatesProvider.overrideWithValue(showBs),
      selectedCurrencyProvider.overrideWithValue(defaultCurrency),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  group('TransactionDateField', () {
    final date = DateTime(2026, 10, 14);

    testWidgets('shows the BS and Gregorian dates together when enabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        _withBs(
          TransactionDateField(selectedDate: date, onTap: () {}),
          showBs: true,
        ),
      );

      expect(find.text('October 14, 2026'), findsOneWidget);
      expect(find.text('Ashwin 28, 2083'), findsOneWidget);
    });

    testWidgets('puts the BS date above the Gregorian date when enabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        _withBs(
          TransactionDateField(selectedDate: date, onTap: () {}),
          showBs: true,
        ),
      );

      final bsTop = tester.getTopLeft(find.text('Ashwin 28, 2083')).dy;
      final adTop = tester.getTopLeft(find.text('October 14, 2026')).dy;

      expect(bsTop, lessThan(adTop));
    });

    testWidgets('shows only the Gregorian date when disabled', (tester) async {
      await tester.pumpWidget(
        _withBs(
          TransactionDateField(selectedDate: date, onTap: () {}),
          showBs: false,
        ),
      );

      expect(find.text('October 14, 2026'), findsOneWidget);
      expect(find.text('Ashwin 28, 2083'), findsNothing);
    });
  });

  group('transaction day headers', () {
    testWidgets('show the BS date under the Gregorian day when enabled', (
      tester,
    ) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 9);

      await tester.pumpWidget(
        _withBs(
          RecentTransactionsSection(
            transactions: AsyncValue.data(
              HomeOverview(
                expense: 10000,
                income: 0,
                net: -10000,
                transactions: [
                  _transaction(id: 1, type: 'expense', date: today),
                ],
              ),
            ),
          ),
          showBs: true,
        ),
      );
      await tester.pumpAndSettle();

      final bs = bsDateFromAd(today);

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('${bs.monthName} ${bs.day}'), findsOneWidget);
    });

    testWidgets('put the BS date above the Gregorian day when enabled', (
      tester,
    ) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 9);

      await tester.pumpWidget(
        _withBs(
          RecentTransactionsSection(
            transactions: AsyncValue.data(
              HomeOverview(
                expense: 10000,
                income: 0,
                net: -10000,
                transactions: [
                  _transaction(id: 1, type: 'expense', date: today),
                ],
              ),
            ),
          ),
          showBs: true,
        ),
      );
      await tester.pumpAndSettle();

      final bs = bsDateFromAd(today);
      final bsTop = tester
          .getTopLeft(find.text('${bs.monthName} ${bs.day}'))
          .dy;
      final adTop = tester.getTopLeft(find.text('Today')).dy;

      expect(bsTop, lessThan(adTop));
    });

    testWidgets('show only the Gregorian day when disabled', (tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 9);

      await tester.pumpWidget(
        _withBs(
          RecentTransactionsSection(
            transactions: AsyncValue.data(
              HomeOverview(
                expense: 10000,
                income: 0,
                net: -10000,
                transactions: [
                  _transaction(id: 1, type: 'expense', date: today),
                ],
              ),
            ),
          ),
          showBs: false,
        ),
      );
      await tester.pumpAndSettle();

      final bs = bsDateFromAd(today);

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('${bs.monthName} ${bs.day}'), findsNothing);
    });

    testWidgets('include the BS year for dates outside the current BS year', (
      tester,
    ) async {
      // Ashwin 28 2083 is the current BS date; a date a BS year earlier must
      // carry its year so the header is not ambiguous.
      final now = DateTime.now();
      final bsNow = bsDateFromAd(now);
      final older = adDateFromBs(BsDate(bsNow.year - 1, 1, 1));

      await tester.pumpWidget(
        _withBs(
          RecentTransactionsSection(
            transactions: AsyncValue.data(
              HomeOverview(
                expense: 10000,
                income: 0,
                net: -10000,
                transactions: [
                  _transaction(id: 1, type: 'expense', date: older),
                ],
              ),
            ),
          ),
          showBs: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Baishakh 1, ${bsNow.year - 1}'), findsOneWidget);
    });
  });
}
