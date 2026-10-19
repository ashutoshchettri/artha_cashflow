import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/calendar/calendar_system.dart';
import 'package:artha_cashflow/core/calendar/nepali_date.dart';
import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/features/settings/calendar_page.dart';
import 'package:artha_cashflow/features/settings/settings_page.dart';
import 'package:artha_cashflow/providers/calendar_provider.dart';
import 'package:artha_cashflow/providers/database_provider.dart';

void main() {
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

  test('defaults to the English calendar', () async {
    final scope = container();

    expect(
      await scope.read(calendarSystemProvider.future),
      CalendarSystem.english,
    );
    expect(scope.read(showBsDatesProvider), isFalse);
  });

  test('choosing Nepali persists the choice and enables BS dates', () async {
    final scope = container();
    await scope.read(calendarSystemProvider.future);

    await scope
        .read(calendarSystemProvider.notifier)
        .setCalendarSystem(CalendarSystem.nepali);

    expect(scope.read(showBsDatesProvider), isTrue);
    expect(await db.appSettingsDao.getValue('calendar_system'), 'nepali');

    // A fresh scope sees the stored choice, so it survives a restart.
    final restarted = container();
    expect(
      await restarted.read(calendarSystemProvider.future),
      CalendarSystem.nepali,
    );
    expect(restarted.read(showBsDatesProvider), isTrue);
  });

  test('an unknown stored value falls back to English', () async {
    await db.appSettingsDao.setValue('calendar_system', 'not-a-calendar');

    final scope = container();

    expect(
      await scope.read(calendarSystemProvider.future),
      CalendarSystem.english,
    );
    expect(scope.read(showBsDatesProvider), isFalse);
  });

  testWidgets('the Calendar page selects a format and previews it', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: CalendarPage()),
      ),
    );
    await tester.pumpAndSettle();

    final today = DateTime.now();
    final bsToday = formatBsDate(today);

    // English is selected by default, so no BS date is shown in the preview.
    expect(find.text('English (AD)'), findsOneWidget);
    expect(find.text('Nepali (BS)'), findsOneWidget);
    expect(find.text(bsToday), findsNothing);

    await tester.tap(find.text('Nepali (BS)'));
    await tester.pumpAndSettle();

    expect(find.text(bsToday), findsOneWidget);
    expect(await db.appSettingsDao.getValue('calendar_system'), 'nepali');
  });

  testWidgets('Settings links to the Calendar page and shows the choice', (
    tester,
  ) async {
    // A tall surface keeps every Settings section on screen so the tile can
    // be tapped without scrolling.
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Calendar'), findsOneWidget);
    // The tile reports the current choice.
    expect(find.text('English (AD)'), findsOneWidget);

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();

    expect(find.text('Nepali (BS)'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
  });
}
