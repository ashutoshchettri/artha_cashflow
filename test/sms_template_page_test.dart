import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/features/settings/sms_template_page.dart';
import 'package:artha_cashflow/features/sms_sync/custom_sms_template.dart';
import 'package:artha_cashflow/providers/database_provider.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> insertAccount(String name) {
    final now = DateTime(2026, 10, 14);
    return db
        .into(db.financialSources)
        .insert(
          FinancialSourcesCompanion.insert(
            name: name,
            type: 'bank',
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Widget app() => ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: const MaterialApp(home: SmsTemplatePage()),
  );

  testWidgets('asks for an account before any account exists', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('Custom SMS Template'), findsOneWidget);
    expect(find.text('No accounts yet'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('lists a saved template with its detected values and account', (
    tester,
  ) async {
    final accountId = await insertAccount('Global Bank');

    await db.appSettingsDao.setValue(
      smsTemplatesSettingKey,
      encodeSmsTemplates([
        SmsCustomTemplate(
          id: 'tpl_saved',
          exampleSms:
              'Global Bank: Rs. 1500.00 debited from A/C 1234 on '
              '14/10/2026 10:30:22. Remarks: KFC Payment',
          financialSourceId: accountId,
        ),
      ]),
    );

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.textContaining('Rs. 1500.00 debited'), findsOneWidget);
    expect(find.text('Expense'), findsOneWidget);
    expect(find.text('Global Bank'), findsOneWidget);
  });

  testWidgets('saves a template after the live preview validates it', (
    tester,
  ) async {
    final accountId = await insertAccount('My Wallet');

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add template'));
    await tester.pumpAndSettle();

    expect(find.text('Add template'), findsWidgets);

    // The save button starts disabled: no example, no account chosen.
    final saveButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save template'),
    );
    expect(saveButton.onPressed, isNull);

    await tester.enterText(
      find.byType(TextField),
      'My Wallet: Rs. 750.00 spent at Store on 14/10/2026. '
      'Remarks: Groceries',
    );
    await tester.pumpAndSettle();

    // Live preview shows what was detected.
    expect(find.text('Detected from your example'), findsOneWidget);
    expect(find.text('Expense'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Wallet · bank').last);
    await tester.pumpAndSettle();

    // The editor sheet is taller than the test viewport; scroll the save
    // button into view before tapping it.
    await tester.ensureVisible(find.text('Save template'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save template'));
    await tester.pumpAndSettle();

    // Sheet closed and the new template is listed.
    expect(find.text('Your templates'), findsOneWidget);
    expect(find.text('My Wallet'), findsOneWidget);

    // It was persisted for the sync service.
    final stored = decodeSmsTemplates(
      await db.appSettingsDao.getValue(smsTemplatesSettingKey),
    );
    expect(stored, hasLength(1));
    expect(stored.single.financialSourceId, accountId);
  });

  testWidgets('blocks saving when the example has no readable amount', (
    tester,
  ) async {
    await insertAccount('Cash');

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add template'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'Cash alert: your account was debited today',
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not find the amount'), findsOneWidget);

    final saveButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save template'),
    );
    expect(saveButton.onPressed, isNull);
  });

  testWidgets('deleting a template removes it from storage', (tester) async {
    final accountId = await insertAccount('Global Bank');

    await db.appSettingsDao.setValue(
      smsTemplatesSettingKey,
      encodeSmsTemplates([
        SmsCustomTemplate(
          id: 'tpl_del',
          exampleSms: 'Global Bank: Rs. 100.00 debited. Remarks: Test',
          financialSourceId: accountId,
        ),
      ]),
    );

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete template'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(
      decodeSmsTemplates(
        await db.appSettingsDao.getValue(smsTemplatesSettingKey),
      ),
      isEmpty,
    );
  });
}
