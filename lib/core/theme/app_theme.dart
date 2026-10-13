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
  // Both stay high-contrast so labels never look washed out. On the AMOLED
  // surfaces the muted tone is a light slate rather than a true grey: a grey
  // secondary text is the classic "invisible in dark mode" mistake.
  static const inkLight = Color(0xFF0F172A);
  static const mutedLight = Color(0xFF475569);
  static const inkDark = Color(0xFFF1F5F9);
  static const mutedDark = Color(0xFFCBD5E1);

  /// Accent used for income sections and amounts in dark mode. The light
  /// value ([tertiary]) is near-black and disappears on the AMOLED
  /// surfaces, so dark mode swaps in the matching light slate.
  static const tertiaryDark = Color(0xFFE2E8F0);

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
  /// Minimum relative luminance for an accent used as text or icons on the
  /// AMOLED surfaces (scaffold `#000000` through cards `#1C1C1C`). At this
  /// tone the accent stays at ~4.5:1 as text on every dark surface, and
  /// [_onPrimary] flips button labels to black so they keep the same ratio
  /// the other way round.
  static const _minDarkAccentLuminance = 0.20;

  static final Map<Color, Color> _darkAccentCache = {};

  /// Lightens [color] toward white until it is readable on dark surfaces.
  ///
  /// Dark-mode accents that are tuned for white backgrounds (deep teal,
  /// slate, indigo…) render dim and greyish as text on black. Blending keeps
  /// the hue while lifting the tone just far enough for AA contrast.
  static Color darkAccent(Color color) {
    if (color.computeLuminance() >= _minDarkAccentLuminance) return color;

    return _darkAccentCache.putIfAbsent(color, () {
      var result = color;

      // Small steps preserve the original hue; stop at the first tone that
      // clears the floor so light accents pass through untouched.
      while (result.computeLuminance() < _minDarkAccentLuminance) {
        result = Color.lerp(result, Colors.white, 0.08)!;
      }

      return result;
    });
  }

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

    // Accents double as text colour (amounts, labels, links), so in dark
    // mode they are lifted to a tone that stays readable on black. Buttons
    // and tinted surfaces follow automatically through [darkAccent]/
    // [_onPrimary].
    final primary = darkAccent(seed);

    return generated.copyWith(
      brightness: Brightness.dark,
      primary: primary,
      onPrimary: _onPrimary(primary),
      secondary: isDefault ? AppColors.secondary : generated.secondary,
      tertiary: isDefault
          ? AppColors.tertiaryDark
          : darkAccent(generated.tertiary),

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

  /// Labels on the accent. The threshold is the luminance where white-on-
  /// accent and black-on-accent cross, so whichever colour is picked lands at
  /// 4.5:1 or better instead of the old 0.5 cut-off that left mid-tone
  /// accents (amber, cyan…) with washed-out white labels.
  static Color _onPrimary(Color seed) =>
      seed.computeLuminance() > 0.18 ? Colors.black : Colors.white;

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
