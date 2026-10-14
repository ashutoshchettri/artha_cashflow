import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/calendar/calendar_system.dart';
import 'dao_providers.dart';

const _calendarSettingKey = 'calendar_system';

/// The calendar used to label dates across the app.
final calendarSystemProvider =
    AsyncNotifierProvider<CalendarNotifier, CalendarSystem>(
        CalendarNotifier.new);

class CalendarNotifier extends AsyncNotifier<CalendarSystem> {
  @override
  Future<CalendarSystem> build() async {
    final dao = ref.read(appSettingsDaoProvider);
    final value = await dao.getValue(_calendarSettingKey);

    return CalendarSystemX.fromString(value);
  }

  Future<void> setCalendarSystem(CalendarSystem system) async {
    // Update the UI immediately.
    state = AsyncData(system);

    try {
      final dao = ref.read(appSettingsDaoProvider);

      await dao.setValue(
        _calendarSettingKey,
        system.key,
      );
    } catch (e, stackTrace) {
      // Reload the previously stored value if saving fails.
      state = AsyncError(e, stackTrace);
      rethrow;
    }
  }
}

/// Whether Bikram Sambat dates should be shown next to the Gregorian ones.
///
/// A plain [Provider] rather than an `AsyncValue` so date-formatting widgets
/// do not each have to unwrap a loading state; it defaults to `false` while
/// the stored choice is still being read.
final showBsDatesProvider = Provider<bool>((ref) {
  final system = ref.watch(calendarSystemProvider).value;

  return system == CalendarSystem.nepali;
});
