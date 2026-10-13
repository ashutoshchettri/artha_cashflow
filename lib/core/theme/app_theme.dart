import 'package:flutter/material.dart';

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

  const AppColors._();
}

class AppTheme {
  static final ColorScheme lightColorScheme =
  ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    tertiary: AppColors.tertiary,
    surface: AppColors.neutral,

    // Solid, high-contrast text on light surfaces.
    onSurface: AppColors.inkLight,
    onSurfaceVariant: AppColors.mutedLight,
  );

  static final ColorScheme darkColorScheme =
  ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.dark,
  ).copyWith(
    brightness: Brightness.dark,
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    tertiary: AppColors.tertiary,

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

  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: lightColorScheme,
      scaffoldBackgroundColor: AppColors.neutral,
    );

    return base.copyWith(
      // The platform font (Roboto on Android, SF on iOS) is used. No bundled
      // or downloaded font, which keeps glyphs crisp and avoids synthesised
      // weights that look pixelated.
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.inkLight,
        displayColor: AppColors.inkLight,
      ),
      appBarTheme: _appBarTheme(AppColors.neutral, lightColorScheme),
    );
  }

  static ThemeData get darkTheme {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: darkColorScheme,
      scaffoldBackgroundColor: AppColors.amoledBlack,
      canvasColor: AppColors.amoledBlack,
    );

    return base.copyWith(
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.amoledSurfaceHigh,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.amoledSurfaceHigh,
        surfaceTintColor: Colors.transparent,
      ),
      appBarTheme: _appBarTheme(AppColors.amoledBlack, darkColorScheme),
      dividerTheme: const DividerThemeData(
        color: AppColors.amoledOutline,
        thickness: 1,
      ),
      textTheme: base.textTheme.apply(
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
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
    );
  }

  const AppTheme._();
}
