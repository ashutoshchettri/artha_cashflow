import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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

    // Text is always pure black on light surfaces.
    onSurface: Colors.black,
    onSurfaceVariant: Colors.black,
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

    // Text is always pure white on dark surfaces.
    onSurface: Colors.white,
    onSurfaceVariant: Colors.white,
    background: AppColors.amoledBlack,
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: lightColorScheme,
      scaffoldBackgroundColor: AppColors.neutral,
      textTheme: GoogleFonts.workSansTextTheme().apply(
        bodyColor: Colors.black,
        displayColor: Colors.black,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: darkColorScheme,
      scaffoldBackgroundColor: AppColors.amoledBlack,
      canvasColor: AppColors.amoledBlack,
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.amoledSurfaceHigh,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.amoledSurfaceHigh,
        surfaceTintColor: Colors.transparent,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.amoledBlack,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.amoledOutline,
        thickness: 1,
      ),
      textTheme: GoogleFonts.workSansTextTheme(
        ThemeData.dark().textTheme,
      ).apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
    );
  }

  const AppTheme._();
}