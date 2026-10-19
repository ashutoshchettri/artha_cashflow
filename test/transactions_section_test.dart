import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/currency/currency.dart';
import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/features/home/widgets/recent_transactions_section.dart';
import 'package:artha_cashflow/providers/currency_provider.dart';
import 'package:artha_cashflow/providers/home_provider.dart';

Transaction _transaction({
  required int id,
  required String type,
  required DateTime date,
  int amountMinor = 10000,
  int? financialSourceId,
  String source = 'manual',
}) {
  return Transaction(
    id: id,
    categoryId: null,
    financialSourceId: financialSourceId,
    type: type,
    amountMinor: amountMinor,
    currency: 'NPR',
    merchant: 'Merchant $id',
    note: null,
    transactionDate: date,
    source: source,
    sourceReference: null,
    rawMessage: null,
    isConfirmed: true,
    createdAt: date,
    updatedAt: date,
  );
}

Widget _wrap(HomeOverview overview) {
  return ProviderScope(
    overrides: [selectedCurrencyProvider.overrideWithValue(defaultCurrency)],
    child: MaterialApp(
      home: Scaffold(
        body: RecentTransactionsSection(
          transactions: AsyncValue.data(overview),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows "Transactions" title without a View all button', (
    tester,
  ) async {
    final now = DateTime.now();
    final overview = HomeOverview(
      expense: 10000,
      income: 20000,
      net: 10000,
      transactions: [
        _transaction(
          id: 1,
          type: 'income',
          date: DateTime(now.year, now.month, now.day, 10, 30),
        ),
        _transaction(
          id: 2,
          type: 'expense',
          date: DateTime(now.year, now.month, now.day, 11, 45),
        ),
      ],
    );

    await tester.pumpWidget(_wrap(overview));
    await tester.pumpAndSettle();

    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('Recent transactions'), findsNothing);
    expect(find.text('View all'), findsNothing);
  });

  testWidgets('groups transactions by day and labels income and expense', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 9);
    final yesterday = today.subtract(const Duration(days: 1));

    final overview = HomeOverview(
      expense: 30000,
      income: 10000,
      net: -20000,
      transactions: [
        _transaction(id: 1, type: 'income', date: today),
        _transaction(id: 2, type: 'expense', date: today),
        _transaction(id: 3, type: 'expense', date: yesterday),
      ],
    );

    await tester.pumpWidget(_wrap(overview));
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);

    // Two income/expense badges per tile, one per transaction.
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Expense'), findsNWidgets(2));
  });

  testWidgets('hides unlinked SMS transactions', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 9);

    final overview = HomeOverview(
      expense: 0,
      income: 0,
      net: 0,
      transactions: [
        _transaction(
          id: 1,
          type: 'expense',
          date: today,
          source: 'sms',
          financialSourceId: null,
        ),
      ],
    );

    await tester.pumpWidget(_wrap(overview));
    await tester.pumpAndSettle();

    expect(find.text('Merchant 1'), findsNothing);
  });
}
