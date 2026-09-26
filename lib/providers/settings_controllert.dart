import 'package:artha_cashflow/providers/settings_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dao_providers.dart';

final settingsControllerProvider =
Provider<SettingsController>((ref) {
  return SettingsController(ref);
});

class SettingsController {
  final Ref ref;

  SettingsController(this.ref);

  Future<void> setValue(
      String key,
      String value,
      ) async {
    final dao = ref.read(appSettingsDaoProvider);

    await dao.setValue(key, value);

    ref.invalidate(settingProvider(key));
    ref.invalidate(allSettingsProvider);
  }

  Future<void> deleteSetting(String key) async {
    final dao = ref.read(appSettingsDaoProvider);

    await dao.deleteSetting(key);

    ref.invalidate(settingProvider(key));
    ref.invalidate(allSettingsProvider);
  }
}