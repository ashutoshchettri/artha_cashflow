/// How often a subscription is charged.
enum BillingCycle {
  once,
  weekly,
  monthly,
  quarterly,
  yearly,
}

extension BillingCycleX on BillingCycle {
  /// Persisted value in `subscriptions.billing_cycle`.
  String get key => name;

  String get label => switch (this) {
    BillingCycle.once => 'One-time',
    BillingCycle.weekly => 'Weekly',
    BillingCycle.monthly => 'Monthly',
    BillingCycle.quarterly => 'Quarterly',
    BillingCycle.yearly => 'Yearly',
  };

  /// Suffix for a price, e.g. "/mo". Empty for one-time purchases.
  String get perLabel => switch (this) {
    BillingCycle.once => '',
    BillingCycle.weekly => '/wk',
    BillingCycle.monthly => '/mo',
    BillingCycle.quarterly => '/qtr',
    BillingCycle.yearly => '/yr',
  };

  bool get isRecurring => this != BillingCycle.once;

  /// Unknown values fall back to [BillingCycle.monthly] so a row written by
  /// a newer build still renders.
  static BillingCycle fromString(String? value) {
    return BillingCycle.values.firstWhere(
      (cycle) => cycle.name == value,
      orElse: () => BillingCycle.monthly,
    );
  }
}

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// Adds [months] to [date], clamping to the end of shorter months and
/// using [anchorDay] as the preferred day so Jan 31 → Feb 28 → Mar 31.
DateTime addMonths(DateTime date, int months, {int? anchorDay}) {
  final totalMonths = date.month - 1 + months;
  final year = date.year + totalMonths ~/ 12;
  final month = totalMonths % 12 + 1;
  final day = (anchorDay ?? date.day).clamp(1, _daysInMonth(year, month));

  return DateTime(
    year,
    month,
    day,
    date.hour,
    date.minute,
  );
}

/// The billing date after [current] for [cycle], or null for one-time
/// purchases which never renew.
///
/// [anchorDay] keeps month-based renewals on the original day of the month
/// after passing through a shorter month.
DateTime? advanceBillingDate(
  DateTime current,
  BillingCycle cycle, {
  int? anchorDay,
}) {
  return switch (cycle) {
    BillingCycle.once => null,
    BillingCycle.weekly => DateTime(
      current.year,
      current.month,
      current.day + 7,
      current.hour,
      current.minute,
    ),
    BillingCycle.monthly => addMonths(current, 1, anchorDay: anchorDay),
    BillingCycle.quarterly => addMonths(current, 3, anchorDay: anchorDay),
    BillingCycle.yearly => addMonths(current, 12, anchorDay: anchorDay),
  };
}

/// The day of the month renewals should land on.
///
/// Normally the start date's day. If the next billing date was moved to a
/// different day (and isn't just the start day clamped to a short month),
/// the next billing date's day wins.
int billingAnchorDay(DateTime startDate, DateTime nextBillingDate) {
  final clampedStartDay = startDate.day.clamp(
    1,
    _daysInMonth(nextBillingDate.year, nextBillingDate.month),
  );

  return nextBillingDate.day == clampedStartDay
      ? startDate.day
      : nextBillingDate.day;
}

/// Cost of one charge expressed per month, in minor units. One-time
/// purchases contribute nothing to the recurring monthly cost.
int monthlyEquivalentMinor(int amountMinor, BillingCycle cycle) {
  return switch (cycle) {
    BillingCycle.once => 0,
    BillingCycle.weekly => (amountMinor * 52 / 12).round(),
    BillingCycle.monthly => amountMinor,
    BillingCycle.quarterly => (amountMinor / 3).round(),
    BillingCycle.yearly => (amountMinor / 12).round(),
  };
}

/// Cost of one charge expressed per year, in minor units.
int yearlyEquivalentMinor(int amountMinor, BillingCycle cycle) {
  return switch (cycle) {
    BillingCycle.once => 0,
    BillingCycle.weekly => amountMinor * 52,
    BillingCycle.monthly => amountMinor * 12,
    BillingCycle.quarterly => amountMinor * 4,
    BillingCycle.yearly => amountMinor,
  };
}

/// Whole days from the start of [today] until [date]; negative when overdue.
int daysUntil(DateTime date, {DateTime? today}) {
  final now = today ?? DateTime.now();
  // UTC so a daylight-saving shift can't turn a day into 23 hours.
  final from = DateTime.utc(now.year, now.month, now.day);
  final to = DateTime.utc(date.year, date.month, date.day);

  return to.difference(from).inDays;
}

/// How many days before a charge is due it can already be marked as paid.
/// Card charges often land a day or two early; any further out means the
/// current period is already paid and the next one simply isn't due yet.
const kPayAheadDays = 3;

/// Whether the charge due on [nextBillingDate] can be recorded now.
bool canRecordPayment(DateTime? nextBillingDate, {DateTime? today}) {
  if (nextBillingDate == null) return false;
  return daysUntil(nextBillingDate, today: today) <= kPayAheadDays;
}
