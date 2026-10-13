import 'package:intl/intl.dart';

import '../../core/utils/sms_fingerprint.dart';

/// A transaction parsed out of a wallet notification.
class ParsedWalletNotification {
  final String packageName;
  final String type;
  final int amountMinor;
  final DateTime transactionDate;
  final String? merchant;
  final String sourceReference;
  final String rawMessage;

  const ParsedWalletNotification({
    required this.packageName,
    required this.type,
    required this.amountMinor,
    required this.transactionDate,
    required this.merchant,
    required this.sourceReference,
    required this.rawMessage,
  });
}

/// Parses the text of a wallet notification into an income or expense.
///
/// Only notifications with a recognizable amount and unambiguous debit or
/// credit wording are accepted; anything else returns `null` and is skipped.
class WalletNotificationParser {
  static final RegExp _amountPattern = RegExp(
    r'(?:NPR|Rs\.?|रु\.?)\s*([0-9][0-9,]*(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _datePattern = RegExp(
    r'(\d{1,2}/\d{1,2}/\d{4})\s+(\d{1,2}:\d{2}(?::\d{2})?)',
  );

  static final RegExp _expenseWords = RegExp(
    r'\b(debited|debit|paid|payment|purchase[d]?|spent|sent|transferred to|'
    r'withdrawn|withdrew)\b',
    caseSensitive: false,
  );

  static final RegExp _incomeWords = RegExp(
    r'\b(credited|credit|received|deposited|deposit|added|refund(?:ed)?|'
    r'cashback|reversed)\b',
    caseSensitive: false,
  );

  static final List<RegExp> _merchantPatterns = [
    RegExp(r'remarks?\s*:\s*(.+)', caseSensitive: false),
    RegExp(r'merchant\s*:\s*(.+)', caseSensitive: false),
    RegExp(
      r"\bto\s+([A-Za-z0-9][A-Za-z0-9 .&'_-]{1,40}?)"
      r"(?=\s+(?:has|was|is|successful|from|on)\b|[.,]|$)",
      caseSensitive: false,
    ),
    RegExp(
      r"\bfrom\s+([A-Za-z0-9][A-Za-z0-9 .&'_-]{1,40}?)"
      r"(?=\s+(?:has|was|is|on)\b|[.,]|$)",
      caseSensitive: false,
    ),
    RegExp(
      r"\bat\s+([A-Za-z0-9][A-Za-z0-9 .&'_-]{1,40}?)"
      r"(?=\s+(?:has|was|is|on)\b|[.,]|$)",
      caseSensitive: false,
    ),
  ];

  static ParsedWalletNotification? parse({
    required String packageName,
    String? title,
    String? text,
    String? bigText,
    required DateTime postedAt,
  }) {
    final body = composeBody(title: title, text: text, bigText: bigText);
    if (body.isEmpty) return null;

    final lower = body.toLowerCase();

    final isExpense = _expenseWords.hasMatch(lower);
    final isIncome = _incomeWords.hasMatch(lower);

    // Ambiguous notifications must not be imported.
    if (isExpense == isIncome) return null;

    final amountMatch = _amountPattern.firstMatch(body);
    if (amountMatch == null) return null;

    final amountText = amountMatch.group(1)!.replaceAll(',', '');
    final amount = double.tryParse(amountText);

    if (amount == null || !amount.isFinite || amount <= 0) return null;

    final amountMinor = (amount * 100).round();

    final type = isExpense ? 'expense' : 'income';
    final transactionDate = _resolveDate(body, postedAt);

    return ParsedWalletNotification(
      packageName: packageName,
      type: type,
      amountMinor: amountMinor,
      transactionDate: transactionDate,
      merchant: _extractMerchant(body),
      sourceReference: notificationSourceReference(
        packageName: packageName,
        body: body,
        transactionDate: transactionDate,
      ),
      rawMessage: body,
    );
  }

  /// The text a notification is parsed from: the expanded big text when the
  /// app provides one, otherwise the title and text joined.
  ///
  /// Public so the import pipeline can show *why* a notification was not
  /// recognized as a transaction.
  static String composeBody({
    String? title,
    String? text,
    String? bigText,
  }) {
    final big = bigText?.trim();
    if (big != null && big.isNotEmpty) return big;

    final parts = [
      title?.trim() ?? '',
      text?.trim() ?? '',
    ].where((part) => part.isNotEmpty);

    return parts.join(' ').trim();
  }

  static DateTime _resolveDate(String body, DateTime postedAt) {
    final match = _datePattern.firstMatch(body);
    if (match == null) return postedAt;

    final time = match.group(2)!.split(':').length == 2
        ? '${match.group(2)}:00'
        : match.group(2)!;

    try {
      return DateFormat('d/M/yyyy HH:mm:ss')
          .parseStrict('${match.group(1)} $time');
    } on FormatException {
      return postedAt;
    }
  }

  static String? _extractMerchant(String body) {
    for (final pattern in _merchantPatterns) {
      final match = pattern.firstMatch(body);
      if (match == null) continue;

      final value = match
          .group(1)!
          .split(RegExp(r'[\r\n]'))
          .first
          .trim()
          // Trim trailing sentence punctuation.
          .replaceAll(RegExp(r'[.,;:\s]+$'), '');

      if (value.isEmpty) continue;

      // "... debited from your eSewa balance" is not a merchant.
      final lower = value.toLowerCase();
      if (lower.startsWith('your ') || lower.startsWith('the ')) continue;

      return value;
    }

    return null;
  }
}
