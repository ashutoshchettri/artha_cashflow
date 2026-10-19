import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import 'dao_providers.dart';

const _themeSettingKey = 'theme';
const _accentColorSettingKey = 'accent_color';
const _backgroundPaletteKey = 'background_palette';
const _materialYouSettingKey = 'material_you';

final themeModeProvider = AsyncNotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() async {
    final dao = ref.read(appSettingsDaoProvider);

    final value = await dao.getValue(_themeSettingKey);

    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };

    // Update the UI immediately.
    state = AsyncData(mode);

    try {
      final dao = ref.read(appSettingsDaoProvider);

      await dao.setValue(_themeSettingKey, value);
    } catch (e, stackTrace) {
      // Reload the previously stored value if saving fails.
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }
}

/// The app's background surface palette. On dark theme modes this selects
/// which dark surface tier set is used (AMOLED black, charcoal, navy, ...).
/// System uses the default palette that matches the app's original surfaces.
final backgroundPaletteProvider =
    AsyncNotifierProvider<BackgroundPaletteNotifier, BackgroundPalette>(
      BackgroundPaletteNotifier.new,
    );

class BackgroundPaletteNotifier extends AsyncNotifier<BackgroundPalette> {
  @override
  Future<BackgroundPalette> build() async {
    final dao = ref.read(appSettingsDaoProvider);
    final value = await dao.getValue(_backgroundPaletteKey);

    return BackgroundPaletteX.fromString(value);
  }

  Future<void> setBackgroundPalette(BackgroundPalette palette) async {
    // Update the UI immediately.
    state = AsyncData(palette);

    try {
      final dao = ref.read(appSettingsDaoProvider);

      await dao.setValue(_backgroundPaletteKey, palette.name);
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }
}

/// The accent colour applied across the app. Changing it rebuilds the whole
/// theme immediately; the choice is persisted in app settings.
final accentColorProvider = AsyncNotifierProvider<AccentColorNotifier, Color>(
  AccentColorNotifier.new,
);

class AccentColorNotifier extends AsyncNotifier<Color> {
  @override
  Future<Color> build() async {
    final dao = ref.read(appSettingsDaoProvider);
    final value = await dao.getValue(_accentColorSettingKey);

    final argb = value == null ? null : int.tryParse(value);

    return argb == null ? AppColors.primary : Color(argb);
  }

  Future<void> setAccentColor(Color color) async {
    // Update the UI immediately.
    state = AsyncData(color);

    try {
      final dao = ref.read(appSettingsDaoProvider);

      await dao.setValue(_accentColorSettingKey, color.toARGB32().toString());
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }
}

/// Whether Material You should derive the palette from the device wallpaper
/// instead of the user's accent colour. Persisted like the other appearance
/// settings.
final materialYouEnabledProvider =
    AsyncNotifierProvider<MaterialYouEnabledNotifier, bool>(
      MaterialYouEnabledNotifier.new,
    );

class MaterialYouEnabledNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final dao = ref.read(appSettingsDaoProvider);
    final value = await dao.getValue(_materialYouSettingKey);

    return value == 'true';
  }

  Future<void> setEnabled(bool enabled) async {
    // Update the UI immediately.
    state = AsyncData(enabled);

    try {
      final dao = ref.read(appSettingsDaoProvider);

      await dao.setValue(_materialYouSettingKey, enabled.toString());
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }
}

/// The wallpaper-derived light and dark schemes, or `null` when the platform
/// does not support dynamic colour. Android 12+ supplies a full core palette;
/// desktop platforms supply a single system accent colour.
final materialYouColorsProvider = FutureProvider<MaterialYouColors?>((
  ref,
) async {
  try {
    final palette = await DynamicColorPlugin.getCorePalette();

    if (palette != null) {
      return MaterialYouColors(
        light: palette.toColorScheme(),
        dark: palette.toColorScheme(brightness: Brightness.dark),
      );
    }

    final accent = await DynamicColorPlugin.getAccentColor();

    if (accent != null) {
      return MaterialYouColors(
        light: AppTheme.lightColorScheme(accent),
        dark: AppTheme.darkColorScheme(accent),
      );
    }
  } catch (_) {
    // The platform channel is absent on unsupported platforms and in tests.
  }

  return null;
});

class MaterialYouColors {
  const MaterialYouColors({required this.light, required this.dark});

  final ColorScheme light;
  final ColorScheme dark;
}

extension BackgroundPaletteX on BackgroundPalette {
  /// Parses persisted palette names; unknown values fall back to the default
  /// system palette so the app still renders sensibly after a rename.
  static BackgroundPalette fromString(String? value) {
    if (value == null) return BackgroundPalette.system;

    return BackgroundPalette.values.firstWhere(
      (p) => p.name == value,
      orElse: () => BackgroundPalette.system,
    );
  }
}
