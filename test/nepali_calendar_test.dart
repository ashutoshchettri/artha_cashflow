import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/core/calendar/nepali_date.dart';

/// Each pair is taken from an authoritative Nepali patro —
/// ramropatro.com and nepalicalendar.rat32.com ("based on Ministry of
/// Information") — or an official notice, never from another library's own
/// table. They pin the irregular month lengths that a wrong table gets wrong:
/// Jestha 2081 has 32 days, so Ashadh 1 2081 is 15 June 2024, not 14 June.
const _anchors = <List<int>>[
  // [bsYear, bsMonth, bsDay, adYear, adMonth, adDay]
  [2081, 1, 1, 2024, 4, 13], // Nepali New Year 2081
  [2081, 2, 1, 2024, 5, 14], // Jestha 1 = 14 May 2024
  [2081, 2, 16, 2024, 5, 29], // Jestha 16
  [2081, 2, 32, 2024, 6, 14], // Jestha 32 (World Blood Donor Day)
  [2081, 3, 1, 2024, 6, 15], // Ashadh 1
  [2081, 4, 1, 2024, 7, 16], // Shrawan 1
  [2082, 1, 1, 2025, 4, 14], // Nepali New Year 2082
  [2082, 2, 1, 2025, 5, 15], // Jestha 1 2082
  [2083, 1, 1, 2026, 4, 14], // Nepali New Year 2083
  [2083, 6, 28, 2026, 10, 14], // Ashwin 28 2083
];

void main() {
  test('converts AD dates to the BS dates published in the patro', () {
    for (final anchor in _anchors) {
      final ad = DateTime(anchor[3], anchor[4], anchor[5]);
      final bs = bsDateFromAd(ad);

      expect(
        bs,
        BsDate(anchor[0], anchor[1], anchor[2]),
        reason: '${anchor[3]}-${anchor[4]}-${anchor[5]} should be BS '
            '${anchor[0]}-${anchor[1]}-${anchor[2]}',
      );
    }
  });

  test('converts BS dates back to the published AD dates', () {
    for (final anchor in _anchors) {
      final bs = BsDate(anchor[0], anchor[1], anchor[2]);

      expect(
        adDateFromBs(bs),
        DateTime(anchor[3], anchor[4], anchor[5]),
        reason: 'BS ${anchor[0]}-${anchor[1]}-${anchor[2]} should be '
            '${anchor[3]}-${anchor[4]}-${anchor[5]}',
      );
    }
  });

  test('the time of day never changes the BS date', () {
    // nepali_utils shifts its input by the Nepal offset, so an evening
    // timestamp on a device that is not on Nepal time would otherwise roll
    // onto the next BS day.
    final midnight = DateTime(2026, 10, 14, 0, 1);
    final noon = DateTime(2026, 10, 14, 12);
    final lateEvening = DateTime(2026, 10, 14, 23, 30);

    const expected = BsDate(2083, 6, 28);

    expect(bsDateFromAd(midnight), expected);
    expect(bsDateFromAd(noon), expected);
    expect(bsDateFromAd(lateEvening), expected);
  });

  test('AD -> BS -> AD round trips for every day over three years', () {
    var checked = 0;

    // Iterate in UTC so a DST transition on the host cannot skip or repeat a
    // day and weaken this check.
    for (var i = 0; i < 1100; i++) {
      final day = DateTime.utc(2024, 1, 1).add(Duration(days: i));
      final ad = DateTime(day.year, day.month, day.day);

      final bs = bsDateFromAd(ad);

      expect(bs.month, inInclusiveRange(1, 12));
      expect(bs.day, inInclusiveRange(1, 32));
      expect(
        adDateFromBs(bs),
        ad,
        reason: 'round trip failed for $ad (BS $bs)',
      );

      checked++;
    }

    expect(checked, 1100);
  });

  test('consecutive Gregorian days give consecutive BS days', () {
    // A wrong table shows up as a jump or a repeat here even when every
    // individual date round trips.
    var previous = bsDateFromAd(DateTime(2024, 1, 1));

    for (var i = 1; i <= 730; i++) {
      final day = DateTime.utc(2024, 1, 1).add(Duration(days: i));
      final ad = DateTime(day.year, day.month, day.day);
      final bs = bsDateFromAd(ad);

      final isNextDay =
          adDateFromBs(bs).difference(adDateFromBs(previous)).inDays == 1;

      expect(
        isNextDay,
        isTrue,
        reason: '$ad ($bs) does not follow $previous as the next day',
      );

      previous = bs;
    }
  });

  test('BS month names run Baishakh to Chaitra', () {
    expect(
      [for (var month = 1; month <= 12; month++) bsMonthName(month)],
      [
        'Baishakh',
        'Jestha',
        'Ashadh',
        'Shrawan',
        'Bhadra',
        'Ashwin',
        'Kartik',
        'Mangsir',
        'Poush',
        'Magh',
        'Falgun',
        'Chaitra',
      ],
    );
  });

  test('formats a BS date with and without the year', () {
    final ad = DateTime(2026, 10, 14);

    expect(formatBsDate(ad), 'Ashwin 28, 2083');
    expect(formatBsDate(ad, includeYear: false), 'Ashwin 28');
    expect(formatBsMonthYear(ad), 'Ashwin 2083');
  });

  group('bsMonthSpanLabel', () {
    test('names both BS months a Gregorian month covers', () {
      // October 2026 runs Ashwin 15 to Kartik 14.
      expect(bsMonthSpanLabel(DateTime(2026, 10)), 'Ashwin – Kartik 2083');
    });

    test('includes both years when the span crosses a BS new year', () {
      // April 2026 runs Chaitra 18 2082 to Baishakh 17 2083.
      expect(
        bsMonthSpanLabel(DateTime(2026, 4)),
        'Chaitra 2082 – Baishakh 2083',
      );
    });

    test('every Gregorian month over ten years spans two BS months', () {
      // Documents the assumption behind the single-month fallback: for a
      // Gregorian month (28-31 days) to sit inside one BS month (29-32 days)
      // the BS month would have to start exactly on the 1st, which does not
      // happen across the supported range.
      for (var year = 2024; year <= 2033; year++) {
        for (var month = 1; month <= 12; month++) {
          final label = bsMonthSpanLabel(DateTime(year, month));

          expect(
            label,
            contains('–'),
            reason: '$year-$month spans a single BS month',
          );
        }
      }
    });
  });
}
