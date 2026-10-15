// ignore_for_file: constant_identifier_names
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum AppFont {
  systemDefault,
  Marope,
  FFCocon,
  GoogleSans,
  GoogleSansRounded,
  Montserrat,
  PlusJakartaSans,
  Poppins,
  SpaceGrotesk,
  WorkSans,
}

extension AppFontX on AppFont {
  String get family => switch (this) {
    AppFont.systemDefault => '',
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

  String get label => switch (this) {
    AppFont.systemDefault => 'System default',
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

  bool get isBundled => this != AppFont.systemDefault;

  String get key => name;

  static AppFont fromString(String? value) {
    if (value == null) return AppFont.systemDefault;

    return AppFont.values.firstWhere(
          (f) => f.name == value,
      orElse: () => AppFont.systemDefault,
    );
  }
}

const String appFontFamily = 'Marope';

const List<Color> _systemSurfaces = [
  Color(0xFF050607),
  Color(0xFF0A0C0E),
  Color(0xFF0F1215),
  Color(0xFF151A1E),
  Color(0xFF1D242A),
];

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

  static const lightSurfaceLowest = Color(0xFFFFFFFF);
  static const lightSurfaceLow = Color(0xFFF1F5F9);
  static const lightSurface = Color(0xFFE9EEF4);
  static const lightSurfaceHigh = Color(0xFFE2E8F0);
  static const lightSurfaceHighest = Color(0xFFD6DEE8);
  static const lightOutline = Color(0xFFCBD5E1);
  static const lightOutlineVariant = Color(0xFFE2E8F0);

  static const inkLight = Color(0xFF0F172A);
  static const mutedLight = Color(0xFF475569);
  static const inkDark = Color(0xFFF1F5F9);
  static const mutedDark = Color(0xFFCBD5E1);

  static const tertiaryDark = Color(0xFFE2E8F0);

  static const List<Color> accentPresets = [
    Color(0xFF0F766E),
    Color(0xFF059669),
    Color(0xFF0891B2),
    Color(0xFF2563EB),
    Color(0xFF4F46E5),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFFDC2626),
    Color(0xFFEA580C),
    Color(0xFFD97706),
    Color(0xFF16A34A),
    Color(0xFF475569),
  ];

  const AppColors._();
}

enum BackgroundPalette {
  system,
  amoled,
  charcoal,
  darkGray,
  navy,
}

extension BackgroundPaletteX on BackgroundPalette {
  String get label => switch (this) {
    BackgroundPalette.system => 'System default',
    BackgroundPalette.amoled => 'AMOLED black',
    BackgroundPalette.charcoal => 'Charcoal',
    BackgroundPalette.darkGray => 'Dark gray',
    BackgroundPalette.navy => 'Navy',
  };

  List<Color> get darkSurfaces => switch (this) {
    BackgroundPalette.system => _systemSurfaces,
    BackgroundPalette.amoled => const [
      Color(0xFF000000),
      Color(0xFF060606),
      Color(0xFF0C0C0C),
      Color(0xFF131313),
      Color(0xFF1B1B1B),
    ],
    BackgroundPalette.charcoal => const [
      Color(0xFF0F1114),
      Color(0xFF14171B),
      Color(0xFF1A1E23),
      Color(0xFF21262C),
      Color(0xFF2A3037),
    ],
    BackgroundPalette.darkGray => const [
      Color(0xFF121212),
      Color(0xFF181818),
      Color(0xFF1F1F1F),
      Color(0xFF272727),
      Color(0xFF303030),
    ],
    BackgroundPalette.navy => const [
      Color(0xFF060A14),
      Color(0xFF0A1020),
      Color(0xFF0F1830),
      Color(0xFF16223F),
      Color(0xFF1F2E52),
    ],
  };

  Color outline() => switch (this) {
    BackgroundPalette.system => const Color(0xFF242B32),
    BackgroundPalette.amoled => const Color(0xFF262626),
    BackgroundPalette.charcoal => const Color(0xFF333A44),
    BackgroundPalette.darkGray => const Color(0xFF3A3A3A),
    BackgroundPalette.navy => const Color(0xFF2B3A5C),
  };

  Color lightSurface() => AppColors.neutral;
}

class AppTheme {
  static const _minDarkAccentLuminance = 0.20;

  static final Map<Color, Color> _darkAccentCache = {};

  static Color darkAccent(Color color) {
    if (color.computeLuminance() >= _minDarkAccentLuminance) return color;

    return _darkAccentCache.putIfAbsent(color, () {
      var result = color;

      while (result.computeLuminance() < _minDarkAccentLuminance) {
        result = Color.lerp(result, Colors.white, 0.08)!;
      }

      return result;
    });
  }

  static ColorScheme lightColorScheme(Color seed) {
    final generated = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    );
    final isDefault = seed == AppColors.primary;

    return generated.copyWith(
      primary: seed,
      onPrimary: _onPrimary(seed),
      primaryContainer: Color.alphaBlend(
        seed.withValues(alpha: 0.12),
        AppColors.lightSurfaceLowest,
      ),
      onPrimaryContainer: Color.lerp(seed, Colors.black, 0.35)!,
      secondary: isDefault ? AppColors.secondary : generated.secondary,
      tertiary: isDefault ? AppColors.tertiary : generated.tertiary,
      surface: AppColors.neutral,
      surfaceDim: AppColors.lightSurfaceHigh,
      surfaceBright: AppColors.lightSurfaceLowest,
      surfaceContainerLowest: AppColors.lightSurfaceLowest,
      surfaceContainerLow: AppColors.lightSurfaceLow,
      surfaceContainer: AppColors.lightSurface,
      surfaceContainerHigh: AppColors.lightSurfaceHigh,
      surfaceContainerHighest: AppColors.lightSurfaceHighest,
      outline: AppColors.lightOutline,
      outlineVariant: AppColors.lightOutlineVariant,
      onSurface: AppColors.inkLight,
      onSurfaceVariant: AppColors.mutedLight,
    );
  }

  static ColorScheme darkColorScheme(
      Color seed, [
        List<Color> surfaces = _systemSurfaces,
        Color? outlineColor,
      ]) {
    final generated = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );
    final isDefault = seed == AppColors.primary;

    final primary = darkAccent(seed);
    final outline =
        outlineColor ?? generated.outline.withValues(alpha: 0.6);

    return generated.copyWith(
      brightness: Brightness.dark,
      primary: primary,
      onPrimary: _onPrimary(primary),
      primaryContainer: Color.alphaBlend(
        primary.withValues(alpha: 0.18),
        surfaces[2],
      ),
      onPrimaryContainer: primary,
      secondary: isDefault ? AppColors.secondary : generated.secondary,
      tertiary: isDefault
          ? AppColors.tertiaryDark
          : darkAccent(generated.tertiary),
      surface: surfaces[0],
      surfaceDim: surfaces[0],
      surfaceBright: surfaces[4],
      surfaceContainerLowest: surfaces[0],
      surfaceContainerLow: surfaces[1],
      surfaceContainer: surfaces[2],
      surfaceContainerHigh: surfaces[3],
      surfaceContainerHighest: surfaces[4],
      outline: outline,
      outlineVariant: Color.lerp(outline, surfaces[0], 0.4)!,
      onSurface: AppColors.inkDark,
      onSurfaceVariant: AppColors.mutedDark,
    );
  }

  static Color _onPrimary(Color seed) =>
      seed.computeLuminance() > 0.18 ? Colors.black : Colors.white;

  static ThemeData lightTheme({
    Color seed = AppColors.primary,
    AppFont font = AppFont.systemDefault,
  }) {
    final scheme = lightColorScheme(seed);
    final fontFamily = font.family;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: fontFamily,
    );

    return _decorate(
      base: base,
      scheme: scheme,
      fontFamily: fontFamily,
      ink: AppColors.inkLight,
    );
  }

  static ThemeData darkTheme({
    Color seed = AppColors.primary,
    BackgroundPalette backgroundPalette = BackgroundPalette.system,
    AppFont font = AppFont.systemDefault,
  }) {
    final surfaces = backgroundPalette.darkSurfaces;
    final scheme = darkColorScheme(seed, surfaces, backgroundPalette.outline());
    final fontFamily = font.family;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: surfaces[0],
      canvasColor: surfaces[0],
      fontFamily: fontFamily,
    );

    return _decorate(
      base: base,
      scheme: scheme,
      fontFamily: fontFamily,
      ink: AppColors.inkDark,
    );
  }

  static ThemeData _decorate({
    required ThemeData base,
    required ColorScheme scheme,
    required String fontFamily,
    required Color ink,
  }) {
    final isDark = scheme.brightness == Brightness.dark;

    final card =
    isDark ? scheme.surfaceContainer : scheme.surfaceContainerLowest;
    final overlay =
    isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest;
    final field =
    isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow;
    final navBar =
    isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest;

    OutlineInputBorder inputBorder(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    final buttonText = TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );

    return base.copyWith(
      textTheme: _refine(
        base.textTheme.apply(
          fontFamily: fontFamily,
          bodyColor: ink,
          displayColor: ink,
        ),
      ),
      appBarTheme: _appBarTheme(scheme.surface, scheme, fontFamily),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: overlay,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: overlay,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: field,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: inputBorder(scheme.outlineVariant),
        enabledBorder: inputBorder(scheme.outlineVariant),
        focusedBorder: inputBorder(scheme.primary, 1.8),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, 1.8),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 1,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBar,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color:
            selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: field,
        selectedColor: scheme.primaryContainer,
        checkmarkColor: scheme.onPrimaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
        isDark ? scheme.surfaceContainerHighest : AppColors.inkLight,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: isDark ? AppColors.inkDark : Colors.white,
        ),
        actionTextColor: isDark ? scheme.primary : scheme.inversePrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  static TextTheme _refine(TextTheme t) {
    return t.copyWith(
      displayLarge: t.displayLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.5,
      ),
      displayMedium: t.displayMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.2,
      ),
      displaySmall: t.displaySmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
      ),
      headlineLarge: t.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
      ),
      headlineMedium: t.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      headlineSmall: t.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: t.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      labelMedium: t.labelMedium?.copyWith(fontWeight: FontWeight.w600),
    );
  }

  static AppBarTheme _appBarTheme(
      Color background,
      ColorScheme scheme,
      String fontFamily,
      ) {
    final isDark = scheme.brightness == Brightness.dark;

    return AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: (isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent),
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