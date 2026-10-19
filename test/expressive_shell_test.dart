import 'package:artha_cashflow/app/home_shell.dart';
import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/providers/database_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async => db.close());

  testWidgets('expressive shell renders and switches tabs', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F766E),
            ),
          ),
          builder: (context, child) => M3ETheme(
            data: M3EThemeData.fromMaterial(Theme.of(context)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    expect(find.text('Ledger'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Loans'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();

    // The pill moves immediately, before the page transition finishes.
    expect(
      tester
          .widget<M3ENavigationBar>(find.byType(M3ENavigationBar))
          .selectedIndex,
      3,
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Artha'), findsOneWidget);
    expect(find.text('Your money, your way.'), findsOneWidget);
    expect(find.text('Accounts'), findsOneWidget);

    await tester.tap(find.text('Loans'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('To receive'), findsOneWidget);
    expect(find.text('To repay'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Add transaction'), findsOneWidget);
    expect(find.text('Expense'), findsWidgets);
    expect(find.text('Income'), findsWidgets);
  });

  testWidgets('settings and navigation fit a phone-sized screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F766E),
            ),
          ),
          builder: (context, child) => M3ETheme(
            data: M3EThemeData.fromMaterial(Theme.of(context)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Artha'), findsOneWidget);
    expect(find.text('Accounts & Categories'), findsOneWidget);
    expect(find.text('Accounts'), findsOneWidget);
  });
}
