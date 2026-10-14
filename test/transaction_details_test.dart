import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/features/home/widgets/recent_transactions_section.dart';
import 'package:artha_cashflow/features/transactions/edit_transaction_sheet.dart';
import 'package:artha_cashflow/features/transactions/transaction_details_sheet.dart';
import 'package:artha_cashflow/features/transactions/widgets/amount_field.dart';
import 'package:artha_cashflow/providers/calendar_provider.dart';
import 'package:artha_cashflow/providers/database_provider.dart';
import 'package:artha_cashflow/providers/home_provider.dart';

void main() {
  late AppDatabase db;
  late int expenseCategoryId;
  late int incomeCategoryId;
  late int transactionId;
  late DateTime today;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());

    final now = DateTime.now();
    today = DateTime(now.year, now.month, now.day, 9);

    expenseCategoryId = await db.categoryDao.insertCategory(
      CategoriesCompanion.insert(
        name: 'Food',
        type: 'expense',
        createdAt: now,
        updatedAt: now,
      ),
    );

    incomeCategoryId = await db.categoryDao.insertCategory(
      CategoriesCompanion.insert(
        name: 'Salary',
        type: 'income',
        createdAt: now,
        updatedAt: now,
      ),
    );

    transactionId = await db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        categoryId: Value(expenseCategoryId),
        type: 'expense',
        amountMinor: 10000,
        merchant: const Value('Coffee Shop'),
        transactionDate: today,
        createdAt: now,
        updatedAt: now,
      ),
    );
  });

  tearDown(() async => db.close());

  Future<void> pumpList(WidgetTester tester) async {
    final now = DateTime.now();
    final overview = HomeOverview(
      expense: 10000,
      income: 0,
      net: -10000,
      transactions: [
        Transaction(
          id: transactionId,
          categoryId: expenseCategoryId,
          financialSourceId: null,
          type: 'expense',
          amountMinor: 10000,
          currency: 'NPR',
          merchant: 'Coffee Shop',
          note: null,
          transactionDate: today,
          source: 'manual',
          sourceReference: null,
          rawMessage: null,
          isConfirmed: true,
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          showBsDatesProvider.overrideWithValue(false),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: RecentTransactionsSection(
              transactions: AsyncValue.data(overview),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openDetails(WidgetTester tester) async {
    await pumpList(tester);
    await tester.tap(find.text('Coffee Shop'));
    await tester.pumpAndSettle();
  }

  Finder inDetails(Finder finder) => find.descendant(
        of: find.byType(TransactionDetailsSheet),
        matching: finder,
      );

  Finder inEdit(Finder finder) => find.descendant(
        of: find.byType(EditTransactionSheet),
        matching: finder,
      );

  /// The edit form is taller than the test viewport and its ListView builds
  /// lazily, so scroll the save button into view before tapping it.
  Future<void> tapSave(WidgetTester tester) async {
    final saveButton = find.text('Save changes');
    // The form's own ListView — not the inner Scrollables that each text
    // field brings with it.
    final formList = find.descendant(
      of: find.byType(EditTransactionSheet),
      matching: find.byType(ListView),
    );

    await tester.dragUntilVisible(
      saveButton,
      formList,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    await tester.tap(saveButton);
    await tester.pumpAndSettle();
  }

  testWidgets('tapping a transaction opens its details with an Edit button',
      (tester) async {
    await openDetails(tester);

    expect(find.byType(TransactionDetailsSheet), findsOneWidget);
    // Merchant, category and amount are all surfaced in the sheet.
    expect(inDetails(find.text('Coffee Shop')), findsOneWidget);
    expect(inDetails(find.text('Food')), findsOneWidget);
    expect(inDetails(find.text('Expense')), findsOneWidget);
    expect(inDetails(find.textContaining('100.00')), findsWidgets);
    expect(inDetails(find.text('Edit')), findsOneWidget);
  });

  testWidgets('editing the amount persists the new value', (tester) async {
    await openDetails(tester);

    await tester.tap(inDetails(find.text('Edit')));
    await tester.pumpAndSettle();

    expect(find.byType(EditTransactionSheet), findsOneWidget);

    final amountField = find.descendant(
      of: find.byType(AmountField),
      matching: find.byType(TextFormField),
    );

    await tester.enterText(amountField, '250');
    await tester.pump();

    await tapSave(tester);

    final updated = await db.transactionDao.getTransactionById(transactionId);
    expect(updated?.amountMinor, 25000);
  });

  testWidgets('changing expense to income and picking a category persists',
      (tester) async {
    await openDetails(tester);

    await tester.tap(inDetails(find.text('Edit')));
    await tester.pumpAndSettle();

    // Switch side and re-pick a category from the income list.
    await tester.tap(inEdit(find.text('Income')));
    await tester.pumpAndSettle();

    await tester.tap(inEdit(find.text('Select a category')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salary').last);
    await tester.pumpAndSettle();

    await tapSave(tester);

    final updated = await db.transactionDao.getTransactionById(transactionId);
    expect(updated?.type, 'income');
    expect(updated?.categoryId, incomeCategoryId);
  });
}
