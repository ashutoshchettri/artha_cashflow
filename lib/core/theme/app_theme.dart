import 'package:flutter/material.dart';

/// Bundled app font. Registered under this family in pubspec.yaml and applied
/// to every text style through [AppTheme].
const String appFontFamily = 'Custom';

class AppColors {
  static const primary = Color(0xFF0F766E);
  static const secondary = Color(0xFFD97706);
  static const tertiary = Color(0xFF1E293B);
  static const neutral = Color(0xFFF8FAFC);

  static const amoledBlack = Color(0xFF000000);
  static const amoledSurface = Color(0xFF0A0A0A);
  static const amoledSurfaceLow = Color(0xFF0F0F0F);
  static const amoledSurfaceHigh = Color(0xFF141414);
  static const amoledSurfaceHighest = Color(0xFF1C1C1C);
  static const amoledOutline = Color(0xFF2A2A2A);

  // Text colours. `ink` is for primary content, `muted` for secondary text.
  // Both stay high-contrast so labels never look washed out.
  static const inkLight = Color(0xFF0F172A);
  static const mutedLight = Color(0xFF475569);
  static const inkDark = Color(0xFFF1F5F9);
  static const mutedDark = Color(0xFF94A3B8);

  /// Accent colours offered in Settings › Theme. The first entry is the
  /// default. A custom colour picked by the user is applied on top of these.
  static const List<Color> accentPresets = [
    Color(0xFF0F766E), // Teal (default)
    Color(0xFF0D9488), // Teal
    Color(0xFF0891B2), // Cyan
    Color(0xFF2563EB), // Blue
    Color(0xFF4F46E5), // Indigo
    Color(0xFF7C3AED), // Violet
    Color(0xFFDB2777), // Pink
    Color(0xFFDC2626), // Red
    Color(0xFFEA580C), // Orange
    Color(0xFFD97706), // Amber
    Color(0xFF16A34A), // Green
    Color(0xFF475569), // Slate
  ];

  const AppColors._();
}

class AppTheme {
  /// Builds the light colour scheme around [seed]. When the seed is the app's
  /// default the original secondary/tertiary accents are kept; for any other
  /// accent the rest of the palette is harmonised from the seed.
  static ColorScheme lightColorScheme(Color seed) {
    final generated = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    );
    final isDefault = seed == AppColors.primary;

    return generated.copyWith(
      primary: seed,
      onPrimary: _onPrimary(seed),
      secondary: isDefault ? AppColors.secondary : generated.secondary,
      tertiary: isDefault ? AppColors.tertiary : generated.tertiary,
      surface: AppColors.neutral,

      // Solid, high-contrast text on light surfaces.
      onSurface: AppColors.inkLight,
      onSurfaceVariant: AppColors.mutedLight,
    );
  }

  static ColorScheme darkColorScheme(Color seed) {
    final generated = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );
    final isDefault = seed == AppColors.primary;

    return generated.copyWith(
      brightness: Brightness.dark,
      primary: seed,
      onPrimary: _onPrimary(seed),
      secondary: isDefault ? AppColors.secondary : generated.secondary,
      tertiary: isDefault ? AppColors.tertiary : generated.tertiary,

      // AMOLED surfaces
      surface: AppColors.amoledBlack,
      surfaceContainerLowest: AppColors.amoledBlack,
      surfaceContainerLow: AppColors.amoledSurfaceLow,
      surfaceContainer: AppColors.amoledSurface,
      surfaceContainerHigh: AppColors.amoledSurfaceHigh,
      surfaceContainerHighest: AppColors.amoledSurfaceHighest,

      // Outlines
      outline: AppColors.amoledOutline,
      outlineVariant: AppColors.amoledOutline,

      // Solid, high-contrast text on dark surfaces.
      onSurface: AppColors.inkDark,
      onSurfaceVariant: AppColors.mutedDark,
    );
  }

  static Color _onPrimary(Color seed) =>
      seed.computeLuminance() > 0.5 ? Colors.black : Colors.white;

  static ThemeData lightTheme({Color seed = AppColors.primary}) {
    final scheme = lightColorScheme(seed);

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.neutral,
      fontFamily: appFontFamily,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: appFontFamily,
        bodyColor: AppColors.inkLight,
        displayColor: AppColors.inkLight,
      ),
      appBarTheme: _appBarTheme(AppColors.neutral, scheme),
    );
  }

  static ThemeData darkTheme({Color seed = AppColors.primary}) {
    final scheme = darkColorScheme(seed);

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.amoledBlack,
      canvasColor: AppColors.amoledBlack,
      fontFamily: appFontFamily,
    );

    return base.copyWith(
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.amoledSurfaceHigh,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.amoledSurfaceHigh,
        surfaceTintColor: Colors.transparent,
      ),
      appBarTheme: _appBarTheme(AppColors.amoledBlack, scheme),
      dividerTheme: const DividerThemeData(
        color: AppColors.amoledOutline,
        thickness: 1,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: appFontFamily,
        bodyColor: AppColors.inkDark,
        displayColor: AppColors.inkDark,
      ),
    );
  }

  static AppBarTheme _appBarTheme(Color background, ColorScheme scheme) {
    return AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: scheme.onSurface),
      actionsIconTheme: IconThemeData(color: scheme.onSurface),
      titleTextStyle: TextStyle(
        fontFamily: appFontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
    );
  }

  const AppTheme._();
}
