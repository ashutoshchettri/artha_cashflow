import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import 'dao_providers.dart';

const _fontSettingKey = 'font';

final fontProvider =
    AsyncNotifierProvider<FontNotifier, AppFont>(FontNotifier.new);

class FontNotifier extends AsyncNotifier<AppFont> {
  @override
  Future<AppFont> build() async {
    final dao = ref.read(appSettingsDaoProvider);
    final value = await dao.getValue(_fontSettingKey);

    return AppFontX.fromString(value);
  }

  Future<void> setFont(AppFont font) async {
    // Update the UI immediately.
    state = AsyncData(font);

    try {
      final dao = ref.read(appSettingsDaoProvider);

      await dao.setValue(
        _fontSettingKey,
        font.key,
      );
    } catch (e, stackTrace) {
      // Reload the previously stored value if saving fails.
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }
}
