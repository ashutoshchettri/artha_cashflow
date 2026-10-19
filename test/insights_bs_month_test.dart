import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'package:artha_cashflow/core/calendar/nepali_date.dart';
import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/features/insights/insights_page.dart';
import 'package:artha_cashflow/providers/calendar_provider.dart';
import 'package:artha_cashflow/providers/database_provider.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async => db.close());

  Future<void> pumpInsights(WidgetTester tester, {required bool showBs}) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          showBsDatesProvider.overrideWithValue(showBs),
        ],
        child: const MaterialApp(home: InsightsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the BS months covering the Gregorian month when enabled', (
    tester,
  ) async {
    await pumpInsights(tester, showBs: true);

    final now = DateTime.now();

    expect(find.text(DateFormat('MMMM yyyy').format(now)), findsOneWidget);
    expect(find.text(bsMonthSpanLabel(now)), findsOneWidget);
  });

  testWidgets('puts the BS months above the Gregorian month when enabled', (
    tester,
  ) async {
    await pumpInsights(tester, showBs: true);

    final now = DateTime.now();
    final bsTop = tester.getTopLeft(find.text(bsMonthSpanLabel(now))).dy;
    final adTop = tester
        .getTopLeft(find.text(DateFormat('MMMM yyyy').format(now)))
        .dy;

    expect(bsTop, lessThan(adTop));
  });

  testWidgets('shows only the Gregorian month when disabled', (tester) async {
    await pumpInsights(tester, showBs: false);

    final now = DateTime.now();

    expect(find.text(DateFormat('MMMM yyyy').format(now)), findsOneWidget);
    expect(find.text(bsMonthSpanLabel(now)), findsNothing);
  });
}
