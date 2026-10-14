import 'package:flutter/foundation.dart';
import 'package:nepali_utils/nepali_utils.dart';

/// A Bikram Sambat (BS) calendar date, without a time component.
///
/// BS months run 1..12 from Baishakh to Chaitra and hold 29–32 days; the
/// lengths are irregular and published per year by the Nepal Calendar
/// Determination Committee, so conversion is a table lookup (via
/// `nepali_utils`) rather than arithmetic.
@immutable
class BsDate {
  const BsDate(this.year, this.month, this.day);

  final int year;

  /// 1 = Baishakh … 12 = Chaitra.
  final int month;

  final int day;

  /// English name of this month, e.g. `Ashwin`.
  String get monthName => bsMonthName(month);

  @override
  bool operator ==(Object other) =>
      other is BsDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$year-$month-$day';
}

/// Converts a Gregorian [ad] date to its Bikram Sambat equivalent.
///
/// The conversion is deliberately date-only. `nepali_utils` shifts the instant
/// it is given by the Nepal offset (+5:45), so handing it a local `DateTime`
/// that carries a time component shifts the result by a day for evening times
/// on devices that are not on Nepal time — a transaction at 23:30 would be
/// labelled with the following BS day. Rebuilding the value as a UTC midnight
/// keeps the calendar day the user sees the only thing that matters, and is
/// independent of the device timezone.
BsDate bsDateFromAd(DateTime ad) {
  final bs = DateTime.utc(ad.year, ad.month, ad.day).toNepaliDateTime();

  return BsDate(bs.year, bs.month, bs.day);
}

/// Converts a Bikram Sambat date back to the Gregorian calendar.
DateTime adDateFromBs(BsDate bs) {
  final ad = NepaliDateTime(bs.year, bs.month, bs.day).toDateTime();

  return DateTime(ad.year, ad.month, ad.day);
}

/// English name of BS month [month] (1 = Baishakh … 12 = Chaitra).
///
/// The names come from `nepali_utils` rather than a local list so the app
/// cannot drift from the calendar data it converts with.
String bsMonthName(int month) {
  final clamped = month.clamp(1, 12);

  return NepaliDateFormat('MMMM', Language.english)
      .format(NepaliDateTime(2083, clamped, 1));
}

/// Short English name of BS month [month], e.g. `Ash`.
String bsMonthShortName(int month) {
  final clamped = month.clamp(1, 12);

  return NepaliDateFormat('MMM', Language.english)
      .format(NepaliDateTime(2083, clamped, 1));
}

/// Formats the Bikram Sambat date for [ad], e.g. `Ashwin 28, 2083`.
String formatBsDate(DateTime ad, {bool includeYear = true}) {
  final bs = bsDateFromAd(ad);

  return includeYear
      ? '${bs.monthName} ${bs.day}, ${bs.year}'
      : '${bs.monthName} ${bs.day}';
}

/// The Bikram Sambat month containing [ad], e.g. `Ashwin 2083`.
String formatBsMonthYear(DateTime ad) {
  final bs = bsDateFromAd(ad);

  return '${bs.monthName} ${bs.year}';
}

/// The BS months a Gregorian month overlaps, e.g. `Ashwin – Kartik 2083`.
///
/// The two calendars do not line up, so a Gregorian month normally straddles
/// two BS months; only when it falls inside one is a single month returned.
/// The BS year is included once, or on both ends when the span crosses a BS
/// new year.
String bsMonthSpanLabel(DateTime gregorianMonth) {
  final start = DateTime(gregorianMonth.year, gregorianMonth.month, 1);

  // Day 0 of the next month is the last day of this one.
  final end = DateTime(gregorianMonth.year, gregorianMonth.month + 1, 0);

  final startBs = bsDateFromAd(start);
  final endBs = bsDateFromAd(end);

  if (startBs.month == endBs.month && startBs.year == endBs.year) {
    return '${startBs.monthName} ${startBs.year}';
  }

  if (startBs.year == endBs.year) {
    return '${startBs.monthName} – ${endBs.monthName} ${startBs.year}';
  }

  return '${startBs.monthName} ${startBs.year} – '
      '${endBs.monthName} ${endBs.year}';
}
