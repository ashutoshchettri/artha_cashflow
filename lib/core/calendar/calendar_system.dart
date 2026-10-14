/// Which calendar the app uses to label dates.
enum CalendarSystem {
  /// Gregorian (AD) dates only — the app's original behaviour.
  english,

  /// Gregorian (AD) dates with the Bikram Sambat (BS) equivalent alongside.
  nepali,
}

extension CalendarSystemX on CalendarSystem {
  /// Name shown in the Settings picker.
  String get label => switch (this) {
        CalendarSystem.english => 'English (AD)',
        CalendarSystem.nepali => 'Nepali (BS)',
      };

  /// One-line explanation shown under the name in the Settings picker.
  String get description => switch (this) {
        CalendarSystem.english => 'Dates shown in the Gregorian calendar',
        CalendarSystem.nepali =>
          'Dates shown in Bikram Sambat and Gregorian',
      };

  /// Persisted settings key for this value.
  String get key => name;

  /// Parses a persisted key; unknown values fall back to [english] so the app
  /// still renders after a rename.
  static CalendarSystem fromString(String? value) {
    if (value == null) return CalendarSystem.english;

    return CalendarSystem.values.firstWhere(
      (system) => system.name == value,
      orElse: () => CalendarSystem.english,
    );
  }
}
