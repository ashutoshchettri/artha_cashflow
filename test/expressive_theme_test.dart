import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:artha_cashflow/core/theme/app_theme.dart';
import 'package:artha_cashflow/features/settings/theme_page.dart';
import 'package:artha_cashflow/providers/database_provider.dart';
import 'package:artha_cashflow/providers/theme_provider.dart';

void main() {
  group('Material 3 Expressive theme', () {
    test('uses expressive shapes for cards, dialogs and buttons', () {
      final theme = AppTheme.lightTheme(seed: AppColors.primary);

      expect(theme.cardTheme.shape, AppShapes.card);
      expect(theme.dialogTheme.shape, AppShapes.dialog);
      expect(
        theme.filledButtonTheme.style?.shape?.resolve({}),
        const StadiumBorder(),
      );
      expect(theme.floatingActionButtonTheme.shape, AppShapes.fab);
    });

    test('uses expressive typography weights and emphasized easing', () {
      final theme = AppTheme.lightTheme(seed: AppColors.primary);

      expect(theme.textTheme.titleLarge?.fontWeight, FontWeight.w800);
      expect(theme.textTheme.headlineSmall?.fontWeight, FontWeight.w800);
      expect(theme.textTheme.labelLarge?.fontWeight, FontWeight.w700);
      expect(
        theme.pageTransitionsTheme.builders[TargetPlatform.android],
        isA<FadeForwardsPageTransitionsBuilder>(),
      );
      expect(theme.splashFactory, InkSparkle.splashFactory);
    });

    test('keeps the chosen accent as the primary colour', () {
      const blue = Color(0xFF2563EB);

      final scheme = AppTheme.lightColorScheme(blue);

      expect(scheme.primary, blue);
      expect(scheme.onPrimary, AppTheme.onAccent(blue));
    });

    test('dark background palettes still replace the generated surfaces', () {
      final theme = AppTheme.darkTheme(
        seed: AppColors.primary,
        backgroundPalette: BackgroundPalette.amoled,
      );

      expect(theme.colorScheme.surface, AppColors.amoledBlack);
      expect(theme.scaffoldBackgroundColor, AppColors.amoledBlack);
    });

    test('a dynamic (wallpaper) scheme wins over the accent seed', () {
      final wallpaper = ColorScheme.fromSeed(
        seedColor: const Color(0xFF6750A4),
        dynamicSchemeVariant: DynamicSchemeVariant.expressive,
      );

      final theme = AppTheme.lightTheme(
        seed: AppColors.primary,
        dynamicScheme: wallpaper,
      );

      expect(theme.colorScheme.primary, wallpaper.primary);
      expect(theme.colorScheme.surface, wallpaper.surface);
    });

    test('dark wallpaper schemes keep their own surfaces', () {
      final wallpaper = ColorScheme.fromSeed(
        seedColor: const Color(0xFF6750A4),
        brightness: Brightness.dark,
        dynamicSchemeVariant: DynamicSchemeVariant.expressive,
      );

      final theme = AppTheme.darkTheme(
        seed: AppColors.primary,
        dynamicScheme: wallpaper,
      );

      expect(theme.colorScheme.primary, wallpaper.primary);
      expect(theme.colorScheme.surface, wallpaper.surface);
    });

  });

  group('Material You setting', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
    tearDown(() async => db.close());

    testWidgets('toggling wallpaper colours persists the choice', (
      tester,
    ) async {
      final wallpaper = MaterialYouColors(
        light: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4)),
        dark: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.dark,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            materialYouColorsProvider.overrideWith((ref) async => wallpaper),
          ],
          child: const MaterialApp(home: ThemePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Wallpaper colours'), findsOneWidget);

      await tester.tap(find.text('Wallpaper colours'));
      await tester.pumpAndSettle();

      expect(await db.appSettingsDao.getValue('material_you'), 'true');
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    });

    test('defaults to off when nothing is stored', () async {
      final scope = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(scope.dispose);

      expect(await scope.read(materialYouEnabledProvider.future), isFalse);
    });
  });
}
