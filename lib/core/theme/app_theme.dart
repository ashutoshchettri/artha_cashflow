import 'package:flutter/material.dart';

// ignore: constant_identifier_names, camel_case_types
// Font family names are proper nouns and intentionally not camelCased.
enum AppFont {
  /// The device's default system font — no bundled font is applied.
  // ignore: constant_identifier_names
  systemDefault,

  /// The app's default bundled sans-serif.
  // ignore: constant_identifier_names
  custom,

  /// Humanist sans with a warm, readable personality.
  // ignore: constant_identifier_names
  Marope,

  /// Compact, geometric sans often used in display settings.
  // ignore: constant_identifier_names
  FFCocon,

  /// Clean, neutral sans used across Google products.
  // ignore: constant_identifier_names
  GoogleSans,

  /// Rounded variant of Google Sans for a softer feel.
  // ignore: constant_identifier_names
  GoogleSansRounded,

  /// Geometric sans with a classic, balanced look.
  // ignore: constant_identifier_names
  Montserrat,

  /// Modern, friendly sans with a slightly condensed proportion.
  // ignore: constant_identifier_names
  PlusJakartaSans,

  /// Geometric sans with a contemporary, clean feel.
  // ignore: constant_identifier_names
  Poppins,

  /// Monospaced geometric sans with a technical look.
  // ignore: constant_identifier_names
  SpaceGrotesk,

  /// Humanist sans designed for screen readability.
  // ignore: constant_identifier_names
  WorkSans,
}

extension AppFontX on AppFont {
  /// The font family string used in [ThemeData.fontFamily].
  /// For the system default, an empty string keeps the platform default.
  String get family => switch (this) {
        AppFont.systemDefault => '',
        AppFont.custom => 'Custom',
        AppFont.Marope => 'Marope',
        AppFont.FFCocon => 'FFCocon',
        AppFont.GoogleSans => 'GoogleSans',
        AppFont.GoogleSansRounded => 'GoogleSansRounded',
        AppFont.Montserrat => 'Montserrat',
        AppFont.PlusJakartaSans => 'PlusJakartaSans',
        AppFont.Poppins => 'Poppins',
        AppFont.SpaceGrotesk => 'SpaceGrotesk',
        AppFont.WorkSans => 'WorkSans',
      };

  /// Human-readable label shown in the Settings picker.
  String get label => switch (this) {
        AppFont.systemDefault => 'System default',
        AppFont.custom => 'Custom',
        AppFont.Marope => 'Marope',
        AppFont.FFCocon => 'FFCocon',
        AppFont.GoogleSans => 'Google Sans',
        AppFont.GoogleSansRounded => 'Google Sans Rounded',
        AppFont.Montserrat => 'Montserrat',
        AppFont.PlusJakartaSans => 'Plus Jakarta Sans',
        AppFont.Poppins => 'Poppins',
        AppFont.SpaceGrotesk => 'Space Grotesk',
        AppFont.WorkSans => 'Work Sans',
      };

  /// Persisted string key for this font.
  String get key => name;

  /// Parses a persisted font key; unknown values fall back to the app
  /// default bundled font.
  static AppFont fromString(String? value) {
    if (value == null) return AppFont.custom;

    return AppFont.values.firstWhere(
      (f) => f.name == value,
      orElse: () => AppFont.custom,
    );
  }
}

/// Bundled app font. Registered under this family in pubspec.yaml and applied
/// to every text style through [AppTheme] when the user has not switched to
/// the system default.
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

/// Built-in surface palettes the user can choose from Settings › Theme.
/// The default, [system], mirrors the current hardcoded dark surfaces so
/// existing themes keep looking identical once the palette setting is added.
enum BackgroundPalette {
  system,
  amoled,
  charcoal,
  darkGray,
  navy,
}

extension BackgroundPaletteX on BackgroundPalette {
  /// Human label shown in the Settings picker.
  String get label => switch (this) {
        BackgroundPalette.system => 'System default',
        BackgroundPalette.amoled => 'AMOLED black',
        BackgroundPalette.charcoal => 'Charcoal',
        BackgroundPalette.darkGray => 'Dark gray',
        BackgroundPalette.navy => 'Navy',
      };

  /// All dark-mode surfaces this palette paints, from the scaffold up to the
  /// brightest card. The theme keeps working because every surface tier is
  /// declared explicitly on the dark [ColorScheme].
  List<Color> get darkSurfaces => switch (this) {
        BackgroundPalette.system => const [
            AppColors.amoledBlack,
            AppColors.amoledSurfaceLow,
            AppColors.amoledSurface,
            AppColors.amoledSurfaceHigh,
            AppColors.amoledSurfaceHighest,
          ],
        BackgroundPalette.amoled => const [
            Color(0xFF000000),
            Color(0xFF050505),
            Color(0xFF0A0A0A),
            Color(0xFF111111),
            Color(0xFF181818),
          ],
        BackgroundPalette.charcoal => const [
            Color(0xFF101214),
            Color(0xFF14161A),
            Color(0xFF181B21),
            Color(0xFF1E2128),
            Color(0xFF272B34),
          ],
        BackgroundPalette.darkGray => const [
            Color(0xFF121212),
            Color(0xFF161616),
            Color(0xFF1E1E1E),
            Color(0xFF252525),
            Color(0xFF2D2D2D),
          ],
        BackgroundPalette.navy => const [
            Color(0xFF070B12),
            Color(0xFF0A101C),
            Color(0xFF121A2A),
            Color(0xFF18223B),
            Color(0xFF212C48),
          ],
      };

  /// Outline colour that stays visible against all surfaces in this palette.
  Color outline() => switch (this) {
        BackgroundPalette.navy => const Color(0xFF2A3550),
        BackgroundPalette.charcoal => const Color(0xFF333A47),
        _ => const Color(0xFF2A2A2A),
      };

  /// Light background used when the user picks a dark palette but the theme
  /// mode is light. Falls back to the existing neutral surface so a dark
  /// palette choice does not turn the light theme black on white.
  Color lightSurface() => AppColors.neutral;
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

  static ColorScheme darkColorScheme(
    Color seed, [
    List<Color> surfaces = const [
      AppColors.amoledBlack,
      AppColors.amoledSurfaceLow,
      AppColors.amoledSurface,
      AppColors.amoledSurfaceHigh,
      AppColors.amoledSurfaceHighest,
    ],
  ]) {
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
    final outline = generated.outline.withValues(alpha: 0.6);

    return generated.copyWith(
      brightness: Brightness.dark,
      primary: primary,
      onPrimary: _onPrimary(primary),
      secondary: isDefault ? AppColors.secondary : generated.secondary,
      tertiary: isDefault
          ? AppColors.tertiaryDark
          : darkAccent(generated.tertiary),

      // Surface tiers, from scaffold to brightest card.
      surface: surfaces[0],
      surfaceContainerLowest: surfaces[0],
      surfaceContainerLow: surfaces[1],
      surfaceContainer: surfaces[2],
      surfaceContainerHigh: surfaces[3],
      surfaceContainerHighest: surfaces[4],

      // Outlines
      outline: outline,
      outlineVariant: outline,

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

  /// Builds a light theme using [seed] for the accent and [font] for the
  /// text font family. When [font] is [AppFont.systemDefault] the platform's
  /// default font is used; otherwise the chosen bundled font is applied.
  static ThemeData lightTheme({
    Color seed = AppColors.primary,
    AppFont font = AppFont.custom,
  }) {
    final scheme = lightColorScheme(seed);

    final fontFamily = font.family;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.neutral,
      fontFamily: fontFamily,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: fontFamily,
        bodyColor: AppColors.inkLight,
        displayColor: AppColors.inkLight,
      ),
      appBarTheme: _appBarTheme(AppColors.neutral, scheme, fontFamily),
    );
  }

  /// Builds a dark theme using [seed] for the accent, [backgroundPalette] for
  /// the dark surface tiers, and [font] for the text font family. When [font]
  /// is [AppFont.systemDefault] the platform's default font is used.
  static ThemeData darkTheme({
    Color seed = AppColors.primary,
    BackgroundPalette backgroundPalette = BackgroundPalette.system,
    AppFont font = AppFont.custom,
  }) {
    final surfaces = backgroundPalette.darkSurfaces;
    final scheme = darkColorScheme(seed, surfaces);

    final fontFamily = font.family;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: surfaces[0],
      canvasColor: surfaces[0],
      fontFamily: fontFamily,
    );

    return base.copyWith(
      dialogTheme: DialogThemeData(
        backgroundColor: surfaces[3],
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaces[3],
        surfaceTintColor: Colors.transparent,
      ),
      appBarTheme: _appBarTheme(surfaces[0], scheme, fontFamily),
      dividerTheme: DividerThemeData(
        color: backgroundPalette.outline().withValues(alpha: 0.6),
        thickness: 1,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: fontFamily,
        bodyColor: AppColors.inkDark,
        displayColor: AppColors.inkDark,
      ),
    );
  }

  static AppBarTheme _appBarTheme(
    Color background,
    ColorScheme scheme,
    String fontFamily,
  ) {
    return AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: scheme.onSurface),
      actionsIconTheme: IconThemeData(color: scheme.onSurface),
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
    );
  }

  const AppTheme._();
}
