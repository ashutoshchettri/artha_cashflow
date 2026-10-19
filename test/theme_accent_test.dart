import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/core/theme/app_theme.dart';
import 'package:artha_cashflow/features/settings/theme_page.dart';
import 'package:artha_cashflow/providers/database_provider.dart';
import 'package:artha_cashflow/providers/theme_provider.dart';

/// Mirrors how ArthaApp builds its theme: it watches the accent colour and
/// exposes the resolved primary so the test can assert the theme updated.
class _Harness extends ConsumerWidget {
  const _Harness();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = ref.watch(accentColorProvider).value ?? AppColors.primary;

    return MaterialApp(
      theme: AppTheme.lightTheme(seed: accent),
      home: Builder(
        builder: (context) => Column(
          children: [
            Text('primary=${Theme.of(context).colorScheme.primary.toARGB32()}'),
            const Expanded(child: ThemePage()),
          ],
        ),
      ),
    );
  }
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));

  tearDown(() async => db.close());

  testWidgets('choosing an accent colour changes the theme immediately', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const _Harness(),
      ),
    );
    await tester.pumpAndSettle();

    const blue = Color(0xFF2563EB);

    expect(
      find.text('primary=${AppColors.primary.toARGB32()}'),
      findsOneWidget,
    );

    final swatch = find.byKey(ValueKey('accent-${blue.toARGB32()}'));

    await tester.scrollUntilVisible(
      swatch,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(swatch);
    await tester.pumpAndSettle();

    expect(find.text('primary=${blue.toARGB32()}'), findsOneWidget);

    // The selection is persisted, so a fresh read returns the same colour.
    final stored = await db.appSettingsDao.getValue('accent_color');
    expect(stored, blue.toARGB32().toString());
  });
}
