import 'package:intl/intl.dart';

import '../../core/calendar/nepali_date.dart';
import '../../core/currency/currency.dart';
import '../../core/utils/billing_cycle.dart';

String formatSubscriptionMoney(int amountMinor, Currency currency) =>
    formatMoney(amountMinor, currency);

/// Formats [amountMinor] in the currency with ISO [code].
String formatMoneyIn(int amountMinor, String code) =>
    formatMoney(amountMinor, currencyFromCode(code));

/// `Oct 26, 2026`, or the Bikram Sambat date when [showBs] is on.
String formatSubscriptionDate(DateTime date, {required bool showBs}) {
  return showBs ? formatBsDate(date) : DateFormat('MMM d, yyyy').format(date);
}

/// Human description of when a charge is due relative to today.
String dueInLabel(DateTime date) {
  final days = daysUntil(date);

  if (days < -1) return 'Overdue by ${-days} days';
  if (days == -1) return 'Overdue by 1 day';
  if (days == 0) return 'Due today';
  if (days == 1) return 'Due tomorrow';
  return 'Due in $days days';
}

/// A rate rounded the way banks quote it, e.g. `152.24`.
String formatRate(double rate) => rate.toStringAsFixed(2);

/// `1 USD = NPR 152.24`.
String rateLabel(String from, Currency to, double rate) =>
    '1 $from = ${moneySymbol(to)}${formatRate(rate)}';

/// Parses a typed exchange rate; null unless it is a positive number.
double? parseRate(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', ''));
  return value == null || value <= 0 ? null : value;
}
