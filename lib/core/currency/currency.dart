import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// A currency the app can label amounts with.
///
/// Amounts are always stored as 2-decimal minor units no matter which currency
/// is selected. Switching currency therefore changes only the symbol shown —
/// it never converts the stored value.
@immutable
class Currency {
  const Currency(this.code, this.name, this.symbol);

  /// ISO 4217 code, e.g. `USD`.
  final String code;

  /// English display name, e.g. `US Dollar`.
  final String name;

  /// The symbol (or short abbreviation) shown before an amount, e.g. `$`.
  final String symbol;

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => code;
}

/// The currency the app uses until the user picks another one.
const defaultCurrency = Currency('NPR', 'Nepalese Rupee', 'NPR');

final _currenciesByCode = Map<String, Currency>.fromIterables(
  worldCurrencies.map((c) => c.code),
  worldCurrencies,
);

/// Looks up a currency by its ISO 4217 [code], falling back to
/// [defaultCurrency] for `null` or unknown values. Map-backed: the list scan
/// ran per incoming SMS and per list row.
Currency currencyFromCode(String? code) {
  if (code == null) return defaultCurrency;

  return _currenciesByCode[code] ?? defaultCurrency;
}

/// Constructing a `NumberFormat` is surprisingly costly, and this runs for
/// every rendered transaction row. The format is locale- and currency-
/// independent ('#,##0.00' with the symbol appended outside), so a single
/// cached instance serves all currencies.
final NumberFormat _moneyFormat = NumberFormat('#,##0.00', 'en');

/// Formats [amountMinor] (stored in 2-decimal minor units) with [currency]'s
/// symbol, e.g. `NPR 1,234.00` or `$1,234.00`.
String formatMoney(int amountMinor, Currency currency) {
  final negative = amountMinor < 0;
  final number = _moneyFormat.format(amountMinor.abs() / 100);

  return '${negative ? '-' : ''}${moneySymbol(currency)}$number';
}

/// The symbol with the spacing an English sentence expects after it — a space
/// after a word-like symbol (`NPR `, `Rs `) and none after a glyph (`$`, `€`).
String moneySymbol(Currency currency) =>
    '${currency.symbol}${_symbolSpacer(currency.symbol)}';

String _symbolSpacer(String symbol) {
  if (symbol.isEmpty) return '';

  final last = symbol.codeUnitAt(symbol.length - 1);
  final isLetter =
      (last >= 0x41 && last <= 0x5A) || (last >= 0x61 && last <= 0x7A);
  final isDigit = last >= 0x30 && last <= 0x39;

  return (isLetter || isDigit) ? ' ' : '';
}

/// Currencies whose symbol is written in a non-Latin script are labelled with
/// their ISO code so the English UI stays left-to-right and legible.
const worldCurrencies = <Currency>[
  Currency('AED', 'United Arab Emirates Dirham', 'AED'),
  Currency('AFN', 'Afghan Afghani', 'AFN'),
  Currency('ALL', 'Albanian Lek', 'L'),
  Currency('AMD', 'Armenian Dram', '֏'),
  Currency('ANG', 'Netherlands Antillean Guilder', 'ƒ'),
  Currency('AOA', 'Angolan Kwanza', 'Kz'),
  Currency('ARS', 'Argentine Peso', '\$'),
  Currency('AUD', 'Australian Dollar', 'A\$'),
  Currency('AWG', 'Aruban Florin', 'ƒ'),
  Currency('AZN', 'Azerbaijani Manat', '₼'),
  Currency('BAM', 'Bosnia-Herzegovina Convertible Mark', 'KM'),
  Currency('BBD', 'Barbadian Dollar', '\$'),
  Currency('BDT', 'Bangladeshi Taka', '৳'),
  Currency('BGN', 'Bulgarian Lev', 'лв'),
  Currency('BHD', 'Bahraini Dinar', 'BHD'),
  Currency('BIF', 'Burundian Franc', 'FBu'),
  Currency('BMD', 'Bermudan Dollar', '\$'),
  Currency('BND', 'Brunei Dollar', '\$'),
  Currency('BOB', 'Bolivian Boliviano', 'Bs.'),
  Currency('BRL', 'Brazilian Real', 'R\$'),
  Currency('BSD', 'Bahamian Dollar', '\$'),
  Currency('BTN', 'Bhutanese Ngultrum', 'Nu.'),
  Currency('BWP', 'Botswanan Pula', 'P'),
  Currency('BYN', 'Belarusian Ruble', 'Br'),
  Currency('BZD', 'Belize Dollar', '\$'),
  Currency('CAD', 'Canadian Dollar', 'C\$'),
  Currency('CDF', 'Congolese Franc', 'FC'),
  Currency('CHF', 'Swiss Franc', 'CHF'),
  Currency('CLP', 'Chilean Peso', '\$'),
  Currency('CNY', 'Chinese Yuan', '¥'),
  Currency('COP', 'Colombian Peso', '\$'),
  Currency('CRC', 'Costa Rican Colón', '₡'),
  Currency('CUP', 'Cuban Peso', '\$'),
  Currency('CVE', 'Cape Verdean Escudo', '\$'),
  Currency('CZK', 'Czech Koruna', 'Kč'),
  Currency('DJF', 'Djiboutian Franc', 'Fdj'),
  Currency('DKK', 'Danish Krone', 'kr'),
  Currency('DOP', 'Dominican Peso', '\$'),
  Currency('DZD', 'Algerian Dinar', 'DA'),
  Currency('EGP', 'Egyptian Pound', 'E£'),
  Currency('ERN', 'Eritrean Nakfa', 'Nfk'),
  Currency('ETB', 'Ethiopian Birr', 'Br'),
  Currency('EUR', 'Euro', '€'),
  Currency('FJD', 'Fijian Dollar', '\$'),
  Currency('FKP', 'Falkland Islands Pound', '£'),
  Currency('GBP', 'British Pound', '£'),
  Currency('GEL', 'Georgian Lari', '₾'),
  Currency('GHS', 'Ghanaian Cedi', '₵'),
  Currency('GIP', 'Gibraltar Pound', '£'),
  Currency('GMD', 'Gambian Dalasi', 'D'),
  Currency('GNF', 'Guinean Franc', 'FG'),
  Currency('GTQ', 'Guatemalan Quetzal', 'Q'),
  Currency('GYD', 'Guyanese Dollar', '\$'),
  Currency('HKD', 'Hong Kong Dollar', 'HK\$'),
  Currency('HNL', 'Honduran Lempira', 'L'),
  Currency('HTG', 'Haitian Gourde', 'G'),
  Currency('HUF', 'Hungarian Forint', 'Ft'),
  Currency('IDR', 'Indonesian Rupiah', 'Rp'),
  Currency('ILS', 'Israeli New Shekel', '₪'),
  Currency('INR', 'Indian Rupee', '₹'),
  Currency('IQD', 'Iraqi Dinar', 'IQD'),
  Currency('IRR', 'Iranian Rial', 'IRR'),
  Currency('ISK', 'Icelandic Króna', 'kr'),
  Currency('JMD', 'Jamaican Dollar', '\$'),
  Currency('JOD', 'Jordanian Dinar', 'JOD'),
  Currency('JPY', 'Japanese Yen', '¥'),
  Currency('KES', 'Kenyan Shilling', 'KSh'),
  Currency('KGS', 'Kyrgystani Som', 'сом'),
  Currency('KHR', 'Cambodian Riel', '៛'),
  Currency('KMF', 'Comorian Franc', 'CF'),
  Currency('KPW', 'North Korean Won', '₩'),
  Currency('KRW', 'South Korean Won', '₩'),
  Currency('KWD', 'Kuwaiti Dinar', 'KD'),
  Currency('KYD', 'Cayman Islands Dollar', '\$'),
  Currency('KZT', 'Kazakhstani Tenge', '₸'),
  Currency('LAK', 'Laotian Kip', '₭'),
  Currency('LBP', 'Lebanese Pound', 'L£'),
  Currency('LKR', 'Sri Lankan Rupee', 'Rs'),
  Currency('LRD', 'Liberian Dollar', '\$'),
  Currency('LSL', 'Lesotho Loti', 'L'),
  Currency('LYD', 'Libyan Dinar', 'LYD'),
  Currency('MAD', 'Moroccan Dirham', 'MAD'),
  Currency('MDL', 'Moldovan Leu', 'L'),
  Currency('MGA', 'Malagasy Ariary', 'Ar'),
  Currency('MKD', 'Macedonian Denar', 'ден'),
  Currency('MMK', 'Myanmar Kyat', 'K'),
  Currency('MNT', 'Mongolian Tugrik', '₮'),
  Currency('MOP', 'Macanese Pataca', 'MOP\$'),
  Currency('MRU', 'Mauritanian Ouguiya', 'UM'),
  Currency('MUR', 'Mauritian Rupee', '₨'),
  Currency('MVR', 'Maldivian Rufiyaa', 'Rf'),
  Currency('MWK', 'Malawian Kwacha', 'MK'),
  Currency('MXN', 'Mexican Peso', '\$'),
  Currency('MYR', 'Malaysian Ringgit', 'RM'),
  Currency('MZN', 'Mozambican Metical', 'MT'),
  Currency('NAD', 'Namibian Dollar', '\$'),
  Currency('NGN', 'Nigerian Naira', '₦'),
  Currency('NIO', 'Nicaraguan Córdoba', 'C\$'),
  Currency('NOK', 'Norwegian Krone', 'kr'),
  Currency('NPR', 'Nepalese Rupee', 'NPR'),
  Currency('NZD', 'New Zealand Dollar', 'NZ\$'),
  Currency('OMR', 'Omani Rial', 'OMR'),
  Currency('PAB', 'Panamanian Balboa', 'B/.'),
  Currency('PEN', 'Peruvian Sol', 'S/'),
  Currency('PGK', 'Papua New Guinean Kina', 'K'),
  Currency('PHP', 'Philippine Peso', '₱'),
  Currency('PKR', 'Pakistani Rupee', '₨'),
  Currency('PLN', 'Polish Złoty', 'zł'),
  Currency('PYG', 'Paraguayan Guarani', '₲'),
  Currency('QAR', 'Qatari Riyal', 'QR'),
  Currency('RON', 'Romanian Leu', 'lei'),
  Currency('RSD', 'Serbian Dinar', 'дин'),
  Currency('RUB', 'Russian Ruble', '₽'),
  Currency('RWF', 'Rwandan Franc', 'FRw'),
  Currency('SAR', 'Saudi Riyal', 'SR'),
  Currency('SBD', 'Solomon Islands Dollar', '\$'),
  Currency('SCR', 'Seychellois Rupee', '₨'),
  Currency('SDG', 'Sudanese Pound', 'SDG'),
  Currency('SEK', 'Swedish Krona', 'kr'),
  Currency('SGD', 'Singapore Dollar', 'S\$'),
  Currency('SHP', 'Saint Helena Pound', '£'),
  Currency('SLE', 'Sierra Leonean Leone', 'Le'),
  Currency('SOS', 'Somali Shilling', 'Sh'),
  Currency('SRD', 'Surinamese Dollar', '\$'),
  Currency('SSP', 'South Sudanese Pound', '£'),
  Currency('STN', 'São Tomé and Príncipe Dobra', 'Db'),
  Currency('SVC', 'Salvadoran Colón', '₡'),
  Currency('SYP', 'Syrian Pound', 'S£'),
  Currency('SZL', 'Swazi Lilangeni', 'L'),
  Currency('THB', 'Thai Baht', '฿'),
  Currency('TJS', 'Tajikistani Somoni', 'ЅМ'),
  Currency('TMT', 'Turkmenistani Manat', 'm'),
  Currency('TND', 'Tunisian Dinar', 'DT'),
  Currency('TOP', 'Tongan Paʻanga', 'T\$'),
  Currency('TRY', 'Turkish Lira', '₺'),
  Currency('TTD', 'Trinidad and Tobago Dollar', '\$'),
  Currency('TWD', 'New Taiwan Dollar', 'NT\$'),
  Currency('TZS', 'Tanzanian Shilling', 'TSh'),
  Currency('UAH', 'Ukrainian Hryvnia', '₴'),
  Currency('UGX', 'Ugandan Shilling', 'USh'),
  Currency('USD', 'US Dollar', '\$'),
  Currency('UYU', 'Uruguayan Peso', '\$'),
  Currency('UZS', 'Uzbekistani Som', "so'm"),
  Currency('VES', 'Venezuelan Bolívar', 'Bs'),
  Currency('VND', 'Vietnamese Dong', '₫'),
  Currency('VUV', 'Vanuatu Vatu', 'VT'),
  Currency('WST', 'Samoan Tala', 'WS\$'),
  Currency('XAF', 'Central African CFA Franc', 'FCFA'),
  Currency('XCD', 'East Caribbean Dollar', '\$'),
  Currency('XOF', 'West African CFA Franc', 'CFA'),
  Currency('XPF', 'CFP Franc', '₣'),
  Currency('YER', 'Yemeni Rial', 'YER'),
  Currency('ZAR', 'South African Rand', 'R'),
  Currency('ZMW', 'Zambian Kwacha', 'ZK'),
  Currency('ZWL', 'Zimbabwean Dollar', '\$'),
];

/// Returns all recognisable symbol and code variations for [currency].
Set<String> currencyTokens(Currency currency) {
  final tokens = <String>{};
  if (currency.code.trim().isNotEmpty) {
    tokens.add(currency.code.trim());
  }
  if (currency.symbol.trim().isNotEmpty) {
    tokens.add(currency.symbol.trim());
  }

  switch (currency.code.toUpperCase()) {
    case 'NPR':
      tokens.addAll(['NPR', 'NRs', 'Nrs', 'Nrs.', 'NRs.', 'Rs.', 'Rs', 'रु.', 'रु']);
      break;
    case 'INR':
      tokens.addAll(['INR', 'Rs.', 'Rs', '₹', 'Re.', 'Re']);
      break;
    case 'BDT':
      tokens.addAll(['BDT', 'TK', 'Tk', 'Tk.', '৳']);
      break;
    case 'PKR':
      tokens.addAll(['PKR', 'Rs.', 'Rs', '₨']);
      break;
    case 'LKR':
      tokens.addAll(['LKR', 'Rs.', 'Rs']);
      break;
    case 'USD':
      tokens.addAll(['USD', r'$', r'US$', r'U.S.$']);
      break;
    case 'EUR':
      tokens.addAll(['EUR', '€']);
      break;
    case 'GBP':
      tokens.addAll(['GBP', '£']);
      break;
    case 'AUD':
      tokens.addAll(['AUD', r'A$', r'AU$', r'$']);
      break;
    case 'CAD':
      tokens.addAll(['CAD', r'C$', r'CA$', r'$']);
      break;
    case 'SGD':
      tokens.addAll(['SGD', r'S$', r'$']);
      break;
    case 'NZD':
      tokens.addAll(['NZD', r'NZ$', r'$']);
      break;
    case 'JPY':
    case 'CNY':
      tokens.addAll([currency.code, '¥']);
      break;
    case 'AED':
      tokens.addAll(['AED', 'DH', 'Dhs', 'Dirhams']);
      break;
    case 'SAR':
      tokens.addAll(['SAR', 'SR', 'Riyals']);
      break;
    case 'QAR':
      tokens.addAll(['QAR', 'QR']);
      break;
    case 'MYR':
      tokens.addAll(['MYR', 'RM']);
      break;
    case 'THB':
      tokens.addAll(['THB', '฿']);
      break;
    case 'PHP':
      tokens.addAll(['PHP', '₱']);
      break;
    case 'IDR':
      tokens.addAll(['IDR', 'Rp']);
      break;
    case 'KRW':
      tokens.addAll(['KRW', '₩']);
      break;
    case 'RUB':
      tokens.addAll(['RUB', '₽']);
      break;
    case 'TRY':
      tokens.addAll(['TRY', '₺', 'TL']);
      break;
    case 'BRL':
      tokens.addAll(['BRL', r'R$', r'$']);
      break;
    case 'ZAR':
      tokens.addAll(['ZAR', 'R']);
      break;
    default:
      if (currency.symbol.contains(r'$')) {
        tokens.add(r'$');
      }
      break;
  }

  return tokens;
}

/// Compiled amount patterns per currency code. `syncInbox` parses the whole
/// inbox in one pass and recompiled these two Regexps per message before.
final _amountPatternCache = <String, RegExp>{};
final _postfixPatternCache = <String, RegExp>{};

/// Builds a regular expression that matches currency amounts for [currency],
/// capturing the numeric portion in group 1.
///
/// Handles both word-like currency markers (e.g. `USD`, `NPR`, `Rs.`) using
/// word boundaries and non-word glyph symbols (e.g. `$`, `€`, `£`, `₹`, `৳`)
/// using non-word lookbehinds.
RegExp amountPatternForCurrency(Currency currency) {
  return _amountPatternCache.putIfAbsent(
    currency.code,
    () => _buildAmountPattern(currency),
  );
}

RegExp _buildAmountPattern(Currency currency) {
  final tokens = currencyTokens(currency).toList()
    ..sort((a, b) => b.length.compareTo(a.length));

  final wordTokens = <String>[];
  final nonWordTokens = <String>[];

  for (final t in tokens) {
    if (RegExp(r'^\w').hasMatch(t)) {
      wordTokens.add(RegExp.escape(t));
    } else {
      nonWordTokens.add(RegExp.escape(t));
    }
  }

  final markerBranches = <String>[];
  if (wordTokens.isNotEmpty) {
    markerBranches.add(r'\b(?:' + wordTokens.join('|') + r')');
  }
  if (nonWordTokens.isNotEmpty) {
    markerBranches.add(r'(?<!\w)(?:' + nonWordTokens.join('|') + r')');
  }

  final markers = markerBranches.join('|');

  return RegExp(
    r'(?:' + markers + r')\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );
}

/// Builds a regular expression that matches postfix currency amounts
/// (e.g. `1,500.00 USD` or `50.00 €`), capturing the numeric portion in group 1.
RegExp postfixAmountPatternForCurrency(Currency currency) {
  return _postfixPatternCache.putIfAbsent(
    currency.code,
    () => _buildPostfixAmountPattern(currency),
  );
}

RegExp _buildPostfixAmountPattern(Currency currency) {
  final tokens = currencyTokens(currency).toList()
    ..sort((a, b) => b.length.compareTo(a.length));

  final wordTokens = <String>[];
  final nonWordTokens = <String>[];

  for (final t in tokens) {
    if (RegExp(r'^\w').hasMatch(t)) {
      wordTokens.add(RegExp.escape(t));
    } else {
      nonWordTokens.add(RegExp.escape(t));
    }
  }

  final markerBranches = <String>[];
  if (wordTokens.isNotEmpty) {
    markerBranches.add(r'(?:' + wordTokens.join('|') + r')\b');
  }
  if (nonWordTokens.isNotEmpty) {
    markerBranches.add(r'(?:' + nonWordTokens.join('|') + r')(?!\w)');
  }

  final markers = markerBranches.join('|');

  return RegExp(
    r'([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*(?:' + markers + r')',
    caseSensitive: false,
  );
}
