import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const primary = Color(0xFF0F766E);
  static const secondary = Color(0xFFD97706);
  static const tertiary = Color(0xFF1E293B);
  static const neutral = Color(0xFFF8FAFC);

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
  );

  static final ColorScheme darkColorScheme =
  ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    tertiary: AppColors.tertiary,
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: lightColorScheme,
      scaffoldBackgroundColor: AppColors.neutral,
      textTheme: GoogleFonts.workSansTextTheme(),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: darkColorScheme,
      textTheme: GoogleFonts.workSansTextTheme(
        ThemeData.dark().textTheme,
      ),
    );
  }

  const AppTheme._();
}