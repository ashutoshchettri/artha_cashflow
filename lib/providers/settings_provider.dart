import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dao_providers.dart';

final settingProvider =
FutureProvider.family<String?, String>((ref, key) {
  final dao = ref.watch(appSettingsDaoProvider);

  return dao.getValue(key);
});

final allSettingsProvider =
FutureProvider((ref) {
  final dao = ref.watch(appSettingsDaoProvider);

  return dao.getAllSettings();
});