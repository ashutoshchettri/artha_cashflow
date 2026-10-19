import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/currency/currency.dart';
import 'package:artha_cashflow/features/home/widgets/overview_card.dart';
import 'package:artha_cashflow/providers/currency_provider.dart';
import 'package:artha_cashflow/providers/home_provider.dart';

Widget _wrap(HomeOverview overview) {
  return ProviderScope(
    overrides: [selectedCurrencyProvider.overrideWithValue(defaultCurrency)],
    child: MaterialApp(
      home: Scaffold(
        body: OverviewCard(
          overview: AsyncValue.data(overview),
          filterLabel: '30 Days',
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows income, expense and net cash flow distinctly', (
    tester,
  ) async {
    final overview = HomeOverview(
      expense: 1234500,
      income: 2000000,
      net: 765500,
      transactions: const [],
    );

    await tester.pumpWidget(_wrap(overview));
    await tester.pumpAndSettle();

    // Headline label + legend label for each of income and expense.
    expect(find.text('Income'), findsNWidgets(2));
    expect(find.text('Expense'), findsNWidgets(2));
    expect(find.text('Net cash flow'), findsOneWidget);

    expect(find.text('NPR 20,000.00'), findsOneWidget);
    expect(find.text('NPR 12,345.00'), findsOneWidget);
    expect(find.text('+ NPR 7,655.00'), findsOneWidget);
  });

  testWidgets('shows a negative net cash flow with a minus sign', (
    tester,
  ) async {
    final overview = HomeOverview(
      expense: 500000,
      income: 200000,
      net: -300000,
      transactions: const [],
    );

    await tester.pumpWidget(_wrap(overview));
    await tester.pumpAndSettle();

    expect(find.text('- NPR 3,000.00'), findsOneWidget);
  });

  testWidgets('renders an all-zero period without errors', (tester) async {
    final overview = HomeOverview(
      expense: 0,
      income: 0,
      net: 0,
      transactions: const [],
    );

    await tester.pumpWidget(_wrap(overview));
    await tester.pumpAndSettle();

    expect(find.text('Income'), findsNWidgets(2));
    expect(find.text('Expense'), findsNWidgets(2));
    expect(find.text('+ NPR 0.00'), findsOneWidget);
  });
}
