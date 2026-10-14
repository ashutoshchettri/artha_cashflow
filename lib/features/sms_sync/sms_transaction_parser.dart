import 'package:intl/intl.dart';

import '../../core/utils/sms_fingerprint.dart';

class ParsedSmsTransaction {
  final String type;
  final int amountMinor;
  final DateTime transactionDate;
  final String? merchant;
  final String sourceReference;
  final String rawMessage;

  /// Set by custom templates that pick their own account. When null, the
  /// sender's mapped account (if any) is used instead.
  final int? financialSourceId;

  const ParsedSmsTransaction({
    required this.type,
    required this.amountMinor,
    required this.transactionDate,
    required this.merchant,
    required this.sourceReference,
    required this.rawMessage,
    this.financialSourceId,
  });
}

class SmsTransactionParser {
  /// Builds an amount regex that recognises the given currency's symbol or
  /// code, followed by an optional space and a numeric amount.
  static RegExp _amountPatternForCurrency(String symbol) {
    final escaped = RegExp.escape(symbol);

    return RegExp(
      r'\b(?:'
      r'$escaped'
      r'|TK'
      r'|Rs\.?'
      r'|रु\.?'
      r')\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
      caseSensitive: false,
    );
  }

  static final RegExp _datePattern = RegExp(
    r'(\d{1,2}/\d{1,2}/\d{4})\s+(\d{1,2}:\d{2}:\d{2})',
  );

  static final RegExp _remarksPattern = RegExp(
    r'Remarks\s*:\s*(.+)',
    caseSensitive: false,
  );

  /// Default amount pattern using common South Asian currency markers.
  static final RegExp _defaultAmountPattern = RegExp(
    r'\b(?:NPR|Rs\.?|रु\.?|TK)\s*([0-9][0-9,]*(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  static ParsedSmsTransaction? parse({
    required String body,
    required String sender,
    required DateTime receivedAt,
    String currencySymbol = '',
  }) {
    final normalized = body.trim();
    if (normalized.isEmpty) return null;

    final lower = normalized.toLowerCase();

    final isExpense = RegExp(
      r'\b(withdrawn|debited|debit|spent|purchase|paid)\b',
    ).hasMatch(lower);

    final isIncome = RegExp(
      r'\b(deposited|credited|credit|received)\b',
    ).hasMatch(lower);

    // Ambiguous messages must not be imported.
    if (isExpense == isIncome) return null;

    final amountPattern = currencySymbol.isNotEmpty
        ? _amountPatternForCurrency(currencySymbol)
        : _defaultAmountPattern;

    final amountMatch = amountPattern.firstMatch(normalized);
    if (amountMatch == null) return null;

    final amountText = amountMatch.group(1)!.replaceAll(',', '');
    final amount = double.tryParse(amountText);

    if (amount == null || !amount.isFinite || amount <= 0) {
      return null;
    }

    final amountMinor = (amount * 100).round();

    final dateMatch = _datePattern.firstMatch(normalized);
    DateTime transactionDate = receivedAt;

    if (dateMatch != null) {
      try {
        transactionDate = DateFormat(
          'd/M/yyyy HH:mm:ss',
        ).parseStrict(
          '${dateMatch.group(1)} ${dateMatch.group(2)}',
        );
      } on FormatException {
        // Fall back to the SMS received timestamp.
      }
    }

    String? merchant;
    final remarksMatch = _remarksPattern.firstMatch(normalized);

    if (remarksMatch != null) {
      merchant = remarksMatch.group(1)!
          .split(RegExp(r'[\r\n]'))
          .first
          .trim();

      if (merchant.isEmpty) {
        merchant = null;
      }
    }

    final type = isExpense ? 'expense' : 'income';

    return ParsedSmsTransaction(
      type: type,
      amountMinor: amountMinor,
      transactionDate: transactionDate,
      merchant: merchant,
      sourceReference: smsSourceReference(
        sender: sender,
        body: normalized,
        transactionDate: transactionDate,
      ),
      rawMessage: normalized,
    );
  }
}