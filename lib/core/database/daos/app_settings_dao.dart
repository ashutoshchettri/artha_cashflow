import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_settings_table.dart';

part 'app_settings_dao.g.dart';

@DriftAccessor(tables: [AppSettings])
class AppSettingsDao extends DatabaseAccessor<AppDatabase>
    with _$AppSettingsDaoMixin {
  AppSettingsDao(super.db);

  Future<AppSetting?> getSetting(String key) {
    return (select(appSettings)
      ..where((tbl) => tbl.key.equals(key)))
        .getSingleOrNull();
  }

  Future<String?> getValue(String key) async {
    final setting = await getSetting(key);
    return setting?.value;
  }

  Future<void> setValue(
      String key,
      String value,
      ) async {
    await into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(
        key: key,
        value: value,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> deleteSetting(String key) {
    return (delete(appSettings)
      ..where((tbl) => tbl.key.equals(key)))
        .go();
  }

  Future<List<AppSetting>> getAllSettings() {
    return (select(appSettings)
      ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.key),
      ]))
        .get();
  }
}