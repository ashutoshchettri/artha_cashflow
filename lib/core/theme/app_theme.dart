// ignore_for_file: constant_identifier_names
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';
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

/// The Material 3 Expressive shape scale.
///
/// Expressive layouts lean on noticeably rounder containers than baseline
/// Material 3: cards and sheets use large radii, while buttons, chips and
/// selection indicators are fully rounded (pill) shapes.
abstract final class AppShapes {
  static const double extraSmall = 8;
  static const double small = 12;
  static const double medium = 16;
  static const double large = 20;
  static const double extraLarge = 24;
  static const double huge = 28;
  static const double sheet = 32;

  static const BorderRadius extraSmallRadius = BorderRadius.all(
    Radius.circular(extraSmall),
  );
  static const BorderRadius smallRadius = BorderRadius.all(
    Radius.circular(small),
  );
  static const BorderRadius mediumRadius = BorderRadius.all(
    Radius.circular(medium),
  );
  static const BorderRadius largeRadius = BorderRadius.all(
    Radius.circular(large),
  );
  static const BorderRadius extraLargeRadius = BorderRadius.all(
    Radius.circular(extraLarge),
  );
  static const BorderRadius hugeRadius = BorderRadius.all(
    Radius.circular(huge),
  );

  static const BorderRadius sheetRadius = BorderRadius.vertical(
    top: Radius.circular(sheet),
  );

  static const StadiumBorder pill = StadiumBorder();

  static const RoundedRectangleBorder card = RoundedRectangleBorder(
    borderRadius: extraLargeRadius,
  );

  static const RoundedRectangleBorder dialog = RoundedRectangleBorder(
    borderRadius: hugeRadius,
  );

  static const RoundedRectangleBorder fab = RoundedRectangleBorder(
    borderRadius: largeRadius,
  );

  static const RoundedRectangleBorder input = RoundedRectangleBorder(
    borderRadius: largeRadius,
  );

  static const RoundedRectangleBorder menu = RoundedRectangleBorder(
    borderRadius: mediumRadius,
  );

  static const RoundedRectangleBorder snackBar = RoundedRectangleBorder(
    borderRadius: mediumRadius,
  );

  static const RoundedRectangleBorder sheetShape = RoundedRectangleBorder(
    borderRadius: sheetRadius,
  );
}

/// Expressive motion tokens.
///
/// Material 3 Expressive uses generous durations and the emphasized easing
/// curves for spatial changes, with quick, standard easing for colour/effects.
abstract final class AppMotion {
  static const Duration quick = Duration(milliseconds: 150);
  static const Duration medium2 = Durations.medium2;
  static const Duration medium4 = Durations.medium4;
  static const Duration standard = Durations.medium2;
  static const Duration emphasized = Durations.long2;
  static const Duration page = Duration(milliseconds: 450);

  static const Curve effects = Easing.standard;
  static const Curve spatial = Easing.emphasizedDecelerate;
  static const Curve emphasizedSpatial = Easing.emphasizedAccelerate;
  static const Curve emphasizedInOut = Curves.easeInOutCubicEmphasized;

  /// A gently springy curve for small, playful transforms such as the
  /// selected navigation indicator.
  static const Curve spring = Cubic(0.34, 1.45, 0.64, 1);
}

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

enum BackgroundPalette { system, amoled, charcoal, darkGray, navy }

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

  /// Builds the light Material You scheme.
  ///
  /// The scheme is generated with Material Color Utilities' *expressive*
  /// variant, which produces the higher-chroma tonal palettes used by Material
  /// 3 Expressive. The selected accent stays the primary colour so the accent
  /// picker remains predictable, while secondary/tertiary and the tonal
  /// surfaces are free to be more vibrant.
  ///
  /// When [dynamicScheme] is supplied (Material You / wallpaper colours), that
  /// scheme is used as-is so the wallpaper palette wins.
  static ColorScheme lightColorScheme(
    Color seed, {
    ColorScheme? dynamicScheme,
    double contrastLevel = 0,
  }) {
    final generated =
        dynamicScheme ??
        ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
          dynamicSchemeVariant: DynamicSchemeVariant.expressive,
          contrastLevel: contrastLevel,
        );

    if (dynamicScheme != null) {
      return generated.copyWith(
        surfaceTint: generated.primary,
        onSurface: AppColors.inkLight,
        onSurfaceVariant: AppColors.mutedLight,
      );
    }

    return generated.copyWith(
      primary: seed,
      onPrimary: _onPrimary(seed),
      primaryContainer: Color.alphaBlend(
        seed.withValues(alpha: 0.18),
        generated.surfaceContainerLowest,
      ),
      onPrimaryContainer: Color.lerp(seed, Colors.black, 0.55)!,
      surfaceTint: seed,
      onSurface: AppColors.inkLight,
      onSurfaceVariant: AppColors.mutedLight,
    );
  }

  /// Builds the dark Material You expressive scheme.
  ///
  /// [surfaces] overrides the generated surface tiers with the user's chosen
  /// background palette (AMOLED black, charcoal, navy, ...). When one of the
  /// dynamic surface lists is passed in, wallpaper colours are preserved.
  static ColorScheme darkColorScheme(
    Color seed, [
    List<Color> surfaces = _systemSurfaces,
    Color? outlineColor,
    ColorScheme? dynamicScheme,
  ]) {
    final generated =
        dynamicScheme ??
        ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
          dynamicSchemeVariant: DynamicSchemeVariant.expressive,
        );

    final isDynamic = dynamicScheme != null;
    final primary = isDynamic ? generated.primary : darkAccent(seed);
    final onPrimary = isDynamic ? generated.onPrimary : _onPrimary(primary);
    final outline = isDynamic
        ? generated.outline
        : (outlineColor ?? generated.outline.withValues(alpha: 0.6));

    return generated.copyWith(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: isDynamic
          ? generated.primaryContainer
          : Color.alphaBlend(primary.withValues(alpha: 0.22), surfaces[2]),
      onPrimaryContainer: isDynamic ? generated.onPrimaryContainer : primary,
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
      surfaceTint: primary,
      onSurface: AppColors.inkDark,
      onSurfaceVariant: AppColors.mutedDark,
    );
  }

  static Color _onPrimary(Color seed) => onAccent(seed);

  /// The foreground colour that stays legible on [color] when it is used as an
  /// accent fill (buttons, indicators, FABs).
  static Color onAccent(Color color) =>
      color.computeLuminance() > 0.18 ? Colors.black : Colors.white;

  static ThemeData lightTheme({
    Color seed = AppColors.primary,
    AppFont font = AppFont.systemDefault,
    ColorScheme? dynamicScheme,
    double contrastLevel = 0,
  }) {
    final scheme = lightColorScheme(
      seed,
      dynamicScheme: dynamicScheme,
      contrastLevel: contrastLevel,
    );
    final fontFamily = font.family.isEmpty ? null : font.family;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: fontFamily,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: _pageTransitions,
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
    ColorScheme? dynamicScheme,
    double contrastLevel = 0,
  }) {
    final isDynamic = dynamicScheme != null;

    // Wallpaper colours should flow through every surface role, unless the
    // user explicitly asked for one of the app's own dark palettes.
    final dynamicSurfaces = dynamicScheme == null
        ? null
        : <Color>[
            dynamicScheme.surface,
            dynamicScheme.surfaceContainerLow,
            dynamicScheme.surfaceContainer,
            dynamicScheme.surfaceContainerHigh,
            dynamicScheme.surfaceContainerHighest,
          ];

    final useDynamicSurfaces =
        isDynamic && backgroundPalette == BackgroundPalette.system;

    final surfaces = useDynamicSurfaces
        ? dynamicSurfaces!
        : backgroundPalette.darkSurfaces;

    final scheme = darkColorScheme(
      seed,
      surfaces,
      backgroundPalette == BackgroundPalette.system
          ? null
          : backgroundPalette.outline(),
      dynamicScheme,
    );

    final fontFamily = font.family.isEmpty ? null : font.family;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: surfaces[0],
      canvasColor: surfaces[0],
      fontFamily: fontFamily,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: _pageTransitions,
    );

    return _decorate(
      base: base,
      scheme: scheme,
      fontFamily: fontFamily,
      ink: AppColors.inkDark,
    );
  }

  static const PageTransitionsTheme _pageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    },
  );

  static ThemeData _decorate({
    required ThemeData base,
    required ColorScheme scheme,
    required String? fontFamily,
    required Color ink,
  }) {
    final card = scheme.surfaceContainerLow;
    final overlay = scheme.surfaceContainerHigh;
    final field = scheme.surfaceContainerHighest;
    final navBar = scheme.surfaceContainer;

    final textTheme = _refine(
      fontFamily == null
          ? base.textTheme.apply(bodyColor: ink, displayColor: ink)
          : base.textTheme.apply(
              fontFamily: fontFamily,
              bodyColor: ink,
              displayColor: ink,
            ),
    );

    final labelStyle = (textTheme.labelLarge ?? const TextStyle()).copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
    );

    final buttonStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
      shape: const WidgetStatePropertyAll(AppShapes.pill),
      textStyle: WidgetStatePropertyAll(labelStyle),
      animationDuration: AppMotion.standard,
      splashFactory: InkSparkle.splashFactory,
    );

    OutlineInputBorder inputBorder(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: AppShapes.largeRadius,
        borderSide: width == 0
            ? BorderSide.none
            : BorderSide(color: color, width: width),
      );
    }

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: _appBarTheme(scheme, fontFamily, textTheme),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: AppShapes.card,
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: overlay,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shape: AppShapes.dialog,
        titleTextStyle: (textTheme.headlineSmall ?? const TextStyle()).copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        contentTextStyle: (textTheme.bodyMedium ?? const TextStyle()).copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        modalBackgroundColor: card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.onSurfaceVariant.withValues(alpha: 0.4),
        dragHandleSize: const Size(32, 4),
        elevation: 1,
        modalElevation: 1,
        shape: AppShapes.sheetShape,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: field,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        border: inputBorder(scheme.outlineVariant, 0),
        enabledBorder: inputBorder(scheme.outlineVariant, 0),
        focusedBorder: inputBorder(scheme.primary, 2),
        errorBorder: inputBorder(scheme.error, 1.5),
        focusedErrorBorder: inputBorder(scheme.error, 2),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        floatingLabelStyle: TextStyle(
          color: scheme.primary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: buttonStyle),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: buttonStyle.copyWith(
          backgroundColor: WidgetStatePropertyAll(scheme.secondaryContainer),
          foregroundColor: WidgetStatePropertyAll(scheme.onSecondaryContainer),
          elevation: const WidgetStatePropertyAll(1),
          shadowColor: WidgetStatePropertyAll(
            scheme.shadow.withValues(alpha: 0.18),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: buttonStyle.copyWith(
          foregroundColor: WidgetStatePropertyAll(scheme.onSurface),
          side: WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: buttonStyle.copyWith(
          foregroundColor: WidgetStatePropertyAll(scheme.primary),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          minimumSize: const WidgetStatePropertyAll(Size(48, 40)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurfaceVariant,
          shape: const CircleBorder(),
          minimumSize: const Size(40, 40),
          padding: const EdgeInsets.all(10),
          animationDuration: AppMotion.standard,
          splashFactory: InkSparkle.splashFactory,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 1,
        focusElevation: 2,
        hoverElevation: 2,
        highlightElevation: 3,
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        shape: AppShapes.fab,
        extendedPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 16,
        ),
        extendedIconLabelSpacing: 10,
        extendedTextStyle: labelStyle,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBar,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: scheme.secondaryContainer,
        indicatorShape: AppShapes.pill,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? scheme.onSecondaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.secondaryContainer,
        secondarySelectedColor: scheme.primaryContainer,
        checkmarkColor: scheme.onSecondaryContainer,
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        shape: AppShapes.pill,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        labelStyle: (textTheme.labelLarge ?? const TextStyle()).copyWith(
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        secondaryLabelStyle: (textTheme.labelLarge ?? const TextStyle())
            .copyWith(color: scheme.onSecondaryContainer),
        elevation: 0,
        pressElevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: (textTheme.bodyMedium ?? const TextStyle()).copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        elevation: 3,
        shape: AppShapes.snackBar,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: buttonStyle.copyWith(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? scheme.secondaryContainer
                : Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? scheme.onSecondaryContainer
                : scheme.onSurfaceVariant;
          }),
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.outline.withValues(alpha: 0.7)),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? Colors.transparent
              : scheme.outline;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? scheme.primary
              : Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(scheme.onPrimary),
        side: BorderSide(color: scheme.outline, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.outline;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHighest,
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: 0.12),
        trackHeight: 8,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: scheme.surfaceContainerHighest,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.24),
        selectionHandleColor: scheme.primary,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        titleTextStyle: (textTheme.bodyLarge ?? const TextStyle()).copyWith(
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        subtitleTextStyle: (textTheme.bodyMedium ?? const TextStyle()).copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        indicatorColor: scheme.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: scheme.outlineVariant,
        labelStyle: (textTheme.titleSmall ?? const TextStyle()).copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: (textTheme.titleSmall ?? const TextStyle())
            .copyWith(fontWeight: FontWeight.w600),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: overlay,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: AppShapes.menu,
        textStyle: textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: AppShapes.extraSmallRadius,
        ),
        textStyle: (textTheme.bodySmall ?? const TextStyle()).copyWith(
          color: scheme.onInverseSurface,
        ),
      ),
      bottomAppBarTheme: BottomAppBarThemeData(
        color: navBar,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const CircularNotchedRectangle(),
        height: 72,
      ),
    );
  }

  static TextTheme _refine(TextTheme t) {
    return t.copyWith(
      displayLarge: t.displayLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.6,
        height: 1.05,
      ),
      displayMedium: t.displayMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.3,
        height: 1.08,
      ),
      displaySmall: t.displaySmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
        height: 1.1,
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
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      titleLarge: t.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      labelMedium: t.labelMedium?.copyWith(fontWeight: FontWeight.w700),
      labelSmall: t.labelSmall?.copyWith(fontWeight: FontWeight.w600),
    );
  }

  static AppBarTheme _appBarTheme(
    ColorScheme scheme,
    String? fontFamily,
    TextTheme textTheme,
  ) {
    final isDark = scheme.brightness == Brightness.dark;

    return AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle:
          (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(statusBarColor: Colors.transparent),
      iconTheme: IconThemeData(color: scheme.onSurface),
      actionsIconTheme: IconThemeData(color: scheme.onSurface),
      titleTextStyle: (textTheme.titleLarge ?? const TextStyle()).copyWith(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
    );
  }

  const AppTheme._();
}
