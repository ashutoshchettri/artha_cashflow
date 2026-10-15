import 'package:intl/intl.dart';

import '../../core/currency/currency.dart';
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
  // Precompiled word patterns; building these per message shows up when the
  // whole inbox is walked on sync.
  static final RegExp _expensePattern = RegExp(
    r'\b(withdrawn|debited|debit|spent|purchase|paid)\b',
  );

  static final RegExp _incomePattern = RegExp(
    r'\b(deposited|credited|credit|received)\b',
  );

  static final RegExp _datePattern = RegExp(
    r'(\d{1,2}/\d{1,2}/\d{4})\s+(\d{1,2}:\d{2}:\d{2})',
  );

  static final RegExp _remarksPattern = RegExp(
    r'Remarks\s*:\s*(.+)',
    caseSensitive: false,
  );

  static final RegExp _lineSepPattern = RegExp(r'[\r\n]');

  static ParsedSmsTransaction? parse({
    required String body,
    required String sender,
    required DateTime receivedAt,
    Currency? currency,
    String? currencyCode,
    String currencySymbol = '',
  }) {
    final normalized = body.trim();
    if (normalized.isEmpty) return null;

    final effectiveCurrency = currency ??
        (currencyCode != null
            ? currencyFromCode(currencyCode)
            : (currencySymbol.isNotEmpty
                ? worldCurrencies.firstWhere(
                    (c) => c.symbol == currencySymbol || c.code == currencySymbol,
                    orElse: () => defaultCurrency,
                  )
                : defaultCurrency));

    final lower = normalized.toLowerCase();

    final isExpense = _expensePattern.hasMatch(lower);

    final isIncome = _incomePattern.hasMatch(lower);

    // Ambiguous messages must not be imported.
    if (isExpense == isIncome) return null;

    final amountMatch = amountPatternForCurrency(effectiveCurrency).firstMatch(normalized) ??
        postfixAmountPatternForCurrency(effectiveCurrency).firstMatch(normalized) ??
        (effectiveCurrency != defaultCurrency
            ? (amountPatternForCurrency(defaultCurrency).firstMatch(normalized) ??
                postfixAmountPatternForCurrency(defaultCurrency).firstMatch(normalized))
            : null);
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
          .split(_lineSepPattern)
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