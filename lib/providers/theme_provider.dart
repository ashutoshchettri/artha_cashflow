import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dao_providers.dart';

const _themeSettingKey = 'theme';

final themeModeProvider =
AsyncNotifierProvider<ThemeModeNotifier, ThemeMode>(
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

      await dao.setValue(
        _themeSettingKey,
        value,
      );
    } catch (e, stackTrace) {
      // Reload the previously stored value if saving fails.
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }
}