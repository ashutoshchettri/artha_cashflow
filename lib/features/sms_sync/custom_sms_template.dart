import 'dart:convert';

import 'package:intl/intl.dart';

import '../../core/currency/currency.dart';
import '../../core/utils/sms_fingerprint.dart';
import 'sms_transaction_parser.dart';

/// The `app_settings` key the user's custom SMS templates are stored under.
const smsTemplatesSettingKey = 'sms_templates';

/// A user-provided bank SMS format.
///
/// [exampleSms] is a real message from their bank. From it, [SmsTemplateEngine]
/// derives where the amount, transaction date and remarks live, and whether
/// messages of this format are expenses or incomes. Messages matching the
/// template are imported directly into [financialSourceId]'s account.
class SmsCustomTemplate {
  final String id;
  final String exampleSms;
  final int financialSourceId;

  const SmsCustomTemplate({
    required this.id,
    required this.exampleSms,
    required this.financialSourceId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'exampleSms': exampleSms,
        'financialSourceId': financialSourceId,
      };

  factory SmsCustomTemplate.fromJson(Map<String, dynamic> json) {
    return SmsCustomTemplate(
      id: json['id'] as String? ?? '',
      exampleSms: json['exampleSms'] as String? ?? '',
      financialSourceId: json['financialSourceId'] as int? ?? 0,
    );
  }
}

/// Decodes the stored template list. Malformed data yields an empty list so a
/// bad value can never break SMS syncing.
List<SmsCustomTemplate> decodeSmsTemplates(String? raw) {
  if (raw == null || raw.trim().isEmpty) return [];

  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(SmsCustomTemplate.fromJson)
        .where((t) => t.exampleSms.trim().isNotEmpty && t.financialSourceId > 0)
        .toList();
  } catch (_) {
    return [];
  }
}

String encodeSmsTemplates(List<SmsCustomTemplate> templates) {
  return jsonEncode(templates.map((t) => t.toJson()).toList());
}

/// Result of analysing an example SMS.
///
/// When [isValid], [pattern] matches other messages of the same format.
/// [amountGroup] is the capturing group number holding the amount;
/// [dateGroup] and [remarksGroup] are null when the example had no date or
/// remarks marker.
class SmsTemplateAnalysis {
  final String? error;
  final String? type;
  final int? amountMinor;
  final DateTime? transactionDate;
  final String? remarks;
  final RegExp? pattern;
  final int amountGroup;
  final int? dateGroup;
  final int? remarksGroup;

  const SmsTemplateAnalysis({
    required this.error,
    required this.type,
    required this.amountMinor,
    required this.transactionDate,
    required this.remarks,
    required this.pattern,
    required this.amountGroup,
    required this.dateGroup,
    required this.remarksGroup,
  });

  bool get isValid => error == null && pattern != null;

  const SmsTemplateAnalysis._valid({
    required this.type,
    required this.amountMinor,
    required this.transactionDate,
    required this.remarks,
    required this.pattern,
    required this.amountGroup,
    required this.dateGroup,
    required this.remarksGroup,
  }) : error = null;

  const SmsTemplateAnalysis._invalid(String message)
      : error = message,
        type = null,
        amountMinor = null,
        transactionDate = null,
        remarks = null,
        pattern = null,
        amountGroup = 0,
        dateGroup = null,
        remarksGroup = null;
}

class SmsTemplateEngine {
  SmsTemplateEngine._();

  /// Fallback amount detection for banks that write `Amount: 1500` without a
  /// currency symbol.
  static final RegExp _labeledAmountPattern = RegExp(
    r'\b(?:amount|amt|total)\b[^0-9\r\n]{0,8}([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  /// Finds an amount match in [text] respecting the chosen [currency],
  /// checking prefix markers, postfix markers, and labeled amounts.
  static RegExpMatch? findAmountMatch(String text, Currency currency) {
    return amountPatternForCurrency(currency).firstMatch(text) ??
        postfixAmountPatternForCurrency(currency).firstMatch(text) ??
        (currency != defaultCurrency
            ? (amountPatternForCurrency(defaultCurrency).firstMatch(text) ??
                postfixAmountPatternForCurrency(defaultCurrency).firstMatch(text))
            : null) ??
        _labeledAmountPattern.firstMatch(text);
  }

  static final RegExp _datePattern = RegExp(
    r'(?:\d{1,4}[-/.]\d{1,2}[-/.]\d{1,4})'
    r'(?:\s+\d{1,2}:\d{2}(?::\d{2})?\s*(?:[AaPp]\.?[Mm]\.?)?)?'
    r'|\d{1,2}[\s-]+[A-Za-z]{3,9}[\s-]+\d{2,4}'
    r'(?:\s+\d{1,2}:\d{2}(?::\d{2})?\s*(?:[AaPp]\.?[Mm]\.?)?)?',
  );

  static final RegExp _remarksMarkerPattern = RegExp(
    r'\b(remarks?|details?|info(?:rmation)?|narrative|note)\s*[:\-]\s*',
    caseSensitive: false,
  );

  static final RegExp _tokenWithDigit = RegExp(r'\d');

  // Expense wording. `DR` is matched case-sensitively separately so an
  // honorific like "Dr." never counts.
  static final RegExp _expenseWords = RegExp(
    r'\b(?:withdrawn|withdrew|withdrawal|debited|debit|spent|purchase|'
    r'purchased|paid|deducted|outgoing|sent)\b',
    caseSensitive: false,
  );

  static final RegExp _incomeWords = RegExp(
    r'\b(?:deposited|deposit|credited|credit|received|refunded|refund|'
    r'incoming)\b',
    caseSensitive: false,
  );

  static final RegExp _expenseAbbreviation = RegExp(r'\bDR\b');
  static final RegExp _incomeAbbreviation = RegExp(r'\bCR\b');

  static final List<String> _dateFormats = [
    'd/M/yyyy HH:mm:ss',
    'd/M/yyyy HH:mm',
    'd/M/yyyy h:mm a',
    'd/M/yyyy',
    'd-M-yyyy HH:mm:ss',
    'd-M-yyyy HH:mm',
    'd-M-yyyy',
    'd MMM yyyy HH:mm:ss',
    'd MMM yyyy h:mm a',
    'd MMM yyyy',
    'd MMM, yyyy',
    'yyyy-MM-dd HH:mm:ss',
    'yyyy-MM-dd HH:mm',
    'yyyy-MM-dd',
    'MM/dd/yyyy HH:mm:ss',
    'MM/dd/yyyy HH:mm',
    'MM/dd/yyyy',
  ];

  /// Analyses [example] and derives a matching pattern from it.
  ///
  /// The example must contain clear expense or income wording and a readable
  /// amount. A date and a remarks marker (`Remarks:`, `Details:`, ...) are
  /// optional.
  ///
  /// [currency] is the selected currency, used to recognize the currency
  /// symbol and code. Falls back to [currencyCode], [currencySymbol], or
  /// [defaultCurrency].
  static SmsTemplateAnalysis analyze(
    String example, {
    Currency? currency,
    String? currencyCode,
    String? currencySymbol,
  }) {
    final effectiveCurrency = currency ??
        (currencyCode != null
            ? currencyFromCode(currencyCode)
            : (currencySymbol != null && currencySymbol.isNotEmpty
                ? worldCurrencies.firstWhere(
                    (c) => c.symbol == currencySymbol || c.code == currencySymbol,
                    orElse: () => defaultCurrency,
                  )
                : defaultCurrency));

    final trimmed = example.trim();

    if (trimmed.isEmpty) {
      return const SmsTemplateAnalysis._invalid(
        'Paste an example message from your bank first.',
      );
    }

    final type = _detectType(trimmed);
    if (type == null) {
      final expense = _expenseWords.hasMatch(trimmed) ||
          _expenseAbbreviation.hasMatch(trimmed);
      final income = _incomeWords.hasMatch(trimmed) ||
          _incomeAbbreviation.hasMatch(trimmed);

      if (expense && income) {
        return const SmsTemplateAnalysis._invalid(
          'The example contains both expense and income wording, so the '
          'direction cannot be detected. Paste a single transaction message.',
        );
      }

      return const SmsTemplateAnalysis._invalid(
        'Could not tell whether this message is an expense or an income. '
        'Include the bank\'s wording, e.g. "debited" or "received".',
      );
    }

    final amountMatch = findAmountMatch(trimmed, effectiveCurrency);

    if (amountMatch == null) {
      return SmsTemplateAnalysis._invalid(
        'Could not find the amount in the example. Include it with the '
        'currency, e.g. "${effectiveCurrency.symbol} 1500.00".',
      );
    }

    final amountMinor = _toMinor(amountMatch.group(1)!);
    if (amountMinor == null) {
      return const SmsTemplateAnalysis._invalid(
        'The amount in the example could not be read.',
      );
    }

    // Dart's Match only exposes capturing groups by number, so compute the
    // span of group 1 inside the whole match.
    final amountWhole = amountMatch.group(0)!;
    final amountText = amountMatch.group(1)!;
    final offsetInMatch = amountWhole.indexOf(amountText);
    final amountStart =
        amountMatch.start + (offsetInMatch > 0 ? offsetInMatch : 0);

    final amountSpan = _Span(
      start: amountStart,
      end: amountStart + amountText.length,
      pattern: r'([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    );

    final dateMatch = _datePattern.firstMatch(trimmed);
    _Span? dateSpan;
    DateTime? exampleDate;

    if (dateMatch != null &&
        !_overlaps(dateMatch.start, dateMatch.end, amountSpan)) {
      dateSpan = _Span(
        start: dateMatch.start,
        end: dateMatch.end,
        pattern: r'((?:\d{1,4}[-/.]\d{1,2}[-/.]\d{1,4})'
            r'(?:\s+\d{1,2}:\d{2}(?::\d{2})?\s*(?:[AaPp]\.?[Mm]\.?)?)?'
            r'|\d{1,2}[\s-]+[A-Za-z]{3,9}[\s-]+\d{2,4}'
            r'(?:\s+\d{1,2}:\d{2}(?::\d{2})?\s*(?:[AaPp]\.?[Mm]\.?)?)?)',
      );
      exampleDate = _parseDate(dateMatch.group(0)!);
    }

    final remarksMatch = _remarksMarkerPattern.firstMatch(trimmed);
    _Span? remarksSpan;
    String? exampleRemarks;

    if (remarksMatch != null &&
        !_overlaps(remarksMatch.start, remarksMatch.end, amountSpan) &&
        (dateSpan == null ||
            !_overlaps(remarksMatch.start, remarksMatch.end, dateSpan))) {
      final lineEnd = _lineEndAfter(trimmed, remarksMatch.end);
      remarksSpan = _Span(
        start: remarksMatch.start,
        end: lineEnd,
        pattern: '${RegExp.escape(remarksMatch.group(1)!)}'
            r'\s*[:\-]?\s*([^\r\n]*)',
      );

      final value = trimmed.substring(remarksMatch.end, lineEnd).trim();
      if (value.isNotEmpty) exampleRemarks = value;
    }

    final spans = <_Span>[
      amountSpan,
      ?dateSpan,
      ?remarksSpan,
    ]..sort((a, b) => a.start.compareTo(b.start));

    // Capturing group numbers follow the spans' order in the pattern.
    for (var i = 0; i < spans.length; i++) {
      spans[i].groupIndex = i + 1;
    }

    final pattern = RegExp(
      _patternSource(trimmed, spans),
      caseSensitive: false,
      dotAll: true,
    );

    return SmsTemplateAnalysis._valid(
      type: type,
      amountMinor: amountMinor,
      transactionDate: exampleDate,
      remarks: exampleRemarks,
      pattern: pattern,
      amountGroup: amountSpan.groupIndex,
      dateGroup: dateSpan?.groupIndex,
      remarksGroup: remarksSpan?.groupIndex,
    );
  }

  /// Parses [body] with [template], returning null when the message does not
  /// follow the template's format.
  ///
  /// [currency] is the selected currency, used to build a currency-aware
  /// amount regex. Falls back to [currencyCode], [currencySymbol], or [defaultCurrency].
  static ParsedSmsTransaction? parse({
    required SmsCustomTemplate template,
    required String body,
    required String sender,
    required DateTime receivedAt,
    Currency? currency,
    String? currencyCode,
    String currencySymbol = '',
  }) {
    final normalized = body.trim();
    if (normalized.isEmpty) return null;

    final analysis = analyze(
      template.exampleSms,
      currency: currency,
      currencyCode: currencyCode,
      currencySymbol: currencySymbol,
    );
    if (!analysis.isValid) return null;

    final match = analysis.pattern!.firstMatch(normalized);
    if (match == null) return null;

    final amountText = match.group(analysis.amountGroup)?.replaceAll(',', '');
    if (amountText == null) return null;

    final amountMinor = _toMinor(amountText);
    if (amountMinor == null) return null;

    // The message itself decides the direction, so one template can cover both
    // debits and credits of the same bank format.
    final type = _detectType(normalized);
    if (type == null) return null;

    var transactionDate = receivedAt;
    final dateGroup = analysis.dateGroup;
    if (dateGroup != null) {
      final dateText = match.group(dateGroup);
      if (dateText != null) {
        transactionDate = _parseDate(dateText.trim()) ?? receivedAt;
      }
    }

    String? remarks;
    final remarksGroup = analysis.remarksGroup;
    if (remarksGroup != null) {
      final value = match.group(remarksGroup)?.trim();
      if (value != null && value.isNotEmpty) remarks = value;
    }

    return ParsedSmsTransaction(
      type: type,
      amountMinor: amountMinor,
      transactionDate: transactionDate,
      merchant: remarks,
      sourceReference: smsSourceReference(
        sender: sender,
        body: normalized,
        transactionDate: transactionDate,
      ),
      rawMessage: normalized,
      financialSourceId: template.financialSourceId,
    );
  }

  /// `expense`, `income`, or null when the wording matches neither direction
  /// or is ambiguous.
  static String? _detectType(String text) {
    final expense = _expenseWords.hasMatch(text) ||
        _expenseAbbreviation.hasMatch(text);
    final income = _incomeWords.hasMatch(text) ||
        _incomeAbbreviation.hasMatch(text);

    if (expense == income) return null;
    return expense ? 'expense' : 'income';
  }

  /// Builds the regex source from [example] with the value spans replaced by
  /// capturing groups. Literal tokens containing a digit (reference numbers,
  /// balances, dates) become `\S+` wildcards so other messages of the same
  /// format still match.
  static String _patternSource(String example, List<_Span> spans) {
    final pieces = <String>[];
    final isSpan = <bool>[];

    void addLiteral(String text) {
      final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
      for (final token in tokens) {
        pieces.add(_isVariableToken(token) ? r'\S+' : RegExp.escape(token));
        isSpan.add(false);
      }
    }

    var pos = 0;
    for (final span in spans) {
      addLiteral(example.substring(pos, span.start));
      pieces.add(span.pattern);
      isSpan.add(true);
      pos = span.end;
    }
    addLiteral(example.substring(pos));

    final out = StringBuffer();
    for (var i = 0; i < pieces.length; i++) {
      if (i > 0) {
        // Whitespace is flexible around captured values (banks write both
        // "Rs.500" and "Rs. 500") but required between literal words.
        out.write(isSpan[i] || isSpan[i - 1] ? r'\s*' : r'\s+');
      }
      out.write(pieces[i]);
    }

    return out.toString();
  }

  static bool _overlaps(int start, int end, _Span span) {
    return start < span.end && end > span.start;
  }

  /// Tokens that legitimately change between messages of the same format:
  /// reference numbers, balances and dates (contain a digit), and the
  /// direction wording itself ("debited" vs "credited", "DR" vs "CR") — the
  /// message's own wording decides the type at parse time.
  static bool _isVariableToken(String token) {
    return _tokenWithDigit.hasMatch(token) ||
        _expenseWords.hasMatch(token) ||
        _incomeWords.hasMatch(token) ||
        _expenseAbbreviation.hasMatch(token) ||
        _incomeAbbreviation.hasMatch(token);
  }

  static int _lineEndAfter(String text, int from) {
    for (var i = from; i < text.length; i++) {
      if (text[i] == '\n' || text[i] == '\r') return i;
    }
    return text.length;
  }

  static int? _toMinor(String amountText) {
    final amount = double.tryParse(amountText.replaceAll(',', ''));

    if (amount == null || !amount.isFinite || amount <= 0) return null;

    return (amount * 100).round();
  }

  static DateTime? _parseDate(String text) {
    final normalized = text.trim();

    for (final format in _dateFormats) {
      try {
        return DateFormat(format).parseStrict(normalized);
      } on FormatException {
        // Try the next format.
      }
    }

    return null;
  }
}

class _Span {
  final int start;
  final int end;
  final String pattern;

  /// Capturing group number in the built pattern; assigned after the spans
  /// are sorted into pattern order.
  int groupIndex = 0;

  _Span({
    required this.start,
    required this.end,
    required this.pattern,
  });
}
