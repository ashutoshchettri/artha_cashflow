import 'package:intl/intl.dart';

class ParsedSmsTransaction {
  final String type;
  final int amountMinor;
  final DateTime transactionDate;
  final String? merchant;
  final String sourceReference;
  final String rawMessage;

  const ParsedSmsTransaction({
    required this.type,
    required this.amountMinor,
    required this.transactionDate,
    required this.merchant,
    required this.sourceReference,
    required this.rawMessage,
  });
}

class SmsTransactionParser {
  static final RegExp _amountPattern = RegExp(
    r'\b(?:NPR|Rs\.?|रु\.?)\s*([0-9][0-9,]*(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _datePattern = RegExp(
    r'(\d{1,2}/\d{1,2}/\d{4})\s+(\d{1,2}:\d{2}:\d{2})',
  );

  static final RegExp _remarksPattern = RegExp(
    r'Remarks\s*:\s*(.+)',
    caseSensitive: false,
  );

  static ParsedSmsTransaction? parse({
    required String body,
    required String sender,
    required DateTime receivedAt,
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

    final amountMatch = _amountPattern.firstMatch(normalized);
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
    final fingerprint = _fingerprint(
      sender: sender,
      body: normalized,
      transactionDate: transactionDate,
    );

    return ParsedSmsTransaction(
      type: type,
      amountMinor: amountMinor,
      transactionDate: transactionDate,
      merchant: merchant,
      sourceReference: 'sms:$fingerprint',
      rawMessage: normalized,
    );
  }

  // Stable FNV-1a fingerprint. It does not rely on Dart's hashCode.
  static String _fingerprint({
    required String sender,
    required String body,
    required DateTime transactionDate,
  }) {
    final input = [
      sender.trim().toLowerCase(),
      transactionDate.millisecondsSinceEpoch.toString(),
      body.trim(),
    ].join('|');

    var hash = 0x811c9dc5;

    for (final byte in input.codeUnits) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xffffffff;
    }

    return hash.toRadixString(16).padLeft(8, '0');
  }
}