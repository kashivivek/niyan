import 'package:intl/intl.dart';

/// Region-aware money and date formatting for display.
///
/// Configured once from the signed-in user's language, currency and region.
/// Use only for display — internal keys like `yyyy-MM` must keep using fixed
/// patterns, since localized digits (e.g. Marathi) would break comparisons.
class AppFormat {
  AppFormat._();

  static String _language = 'en';
  static String _currency = 'USD';
  static String _numberLocale = 'en_US';
  static String _dateLocale = 'en_US';

  static String get currency => _currency;
  static String get region => _region;
  static String _region = 'US';

  /// Default region for a currency, used until the user picks one.
  static const Map<String, String> currencyRegion = {
    'USD': 'US', 'INR': 'IN', 'GBP': 'GB', 'EUR': 'IE', 'CAD': 'CA',
    'AUD': 'AU', 'NZD': 'NZ', 'SGD': 'SG', 'AED': 'AE', 'SAR': 'SA',
    'QAR': 'QA', 'KWD': 'KW', 'JPY': 'JP', 'CNY': 'CN', 'HKD': 'HK',
    'CHF': 'CH', 'ZAR': 'ZA', 'NGN': 'NG', 'KES': 'KE', 'BRL': 'BR',
    'MXN': 'MX', 'PHP': 'PH', 'MYR': 'MY', 'IDR': 'ID', 'THB': 'TH',
    'LKR': 'LK', 'BDT': 'BD', 'PKR': 'PK', 'NPR': 'NP',
  };

  static void configure({
    required String language,
    required String currency,
    String? region,
  }) {
    _language = language.isEmpty ? 'en' : language;
    _currency = currency.isEmpty ? 'USD' : currency;
    _region = (region != null && region.isNotEmpty)
        ? region
        : (currencyRegion[_currency] ?? 'US');
    _numberLocale = _resolveNumberLocale();
    _dateLocale = _resolveDateLocale();
  }

  static String _resolveNumberLocale() {
    for (final candidate in ['${_language}_$_region', _language, 'en_$_region', 'en']) {
      if (!NumberFormat.localeExists(candidate)) continue;
      // Keep Western digits for money so amounts read consistently (e.g. Marathi
      // would otherwise use Devanagari digits and lose lakh grouping).
      if (NumberFormat.decimalPattern(candidate).symbols.ZERO_DIGIT != '0') continue;
      return candidate;
    }
    return 'en';
  }

  static String _resolveDateLocale() {
    for (final candidate in ['${_language}_$_region', _language, 'en_$_region']) {
      if (DateFormat.localeExists(candidate)) return candidate;
    }
    return 'en';
  }

  static String money(double amount, {String? currency, bool noDecimals = false}) {
    final code = (currency == null || currency.isEmpty) ? _currency : currency;
    final format = NumberFormat.simpleCurrency(locale: _numberLocale, name: code);
    if (noDecimals) {
      return NumberFormat.simpleCurrency(
              locale: _numberLocale, name: code, decimalDigits: 0)
          .format(amount);
    }
    return format.format(amount);
  }

  static String currencySymbol([String? currency]) =>
      NumberFormat.simpleCurrency(
              locale: _numberLocale,
              name: (currency == null || currency.isEmpty) ? _currency : currency)
          .currencySymbol;

  static String number(num value) =>
      NumberFormat.decimalPattern(_numberLocale).format(value);

  /// Money with the ISO code instead of a symbol (e.g. "INR 12,34,567.00"),
  /// for PDFs whose fonts may lack symbols like ₹.
  static String moneyCode(double amount, {String? currency}) {
    final code = (currency == null || currency.isEmpty) ? _currency : currency;
    final digits = NumberFormat.simpleCurrency(locale: _numberLocale, name: code).decimalDigits ?? 2;
    final n = NumberFormat.currency(locale: _numberLocale, symbol: '', decimalDigits: digits)
        .format(amount)
        .replaceAll('\u00a0', ' ')
        .trim();
    return '$code $n';
  }

  /// Plain number for CSV (no grouping, '.' decimal) so spreadsheets can sum it.
  static String csvAmount(double amount) => amount.toStringAsFixed(2);

  static String date(DateTime d) => DateFormat.yMMMd(_dateLocale).format(d);
  static String shortDate(DateTime d) => DateFormat.MMMd(_dateLocale).format(d);
  static String monthYear(DateTime d) => DateFormat.yMMM(_dateLocale).format(d);
  static String monthYearLong(DateTime d) =>
      DateFormat.yMMMM(_dateLocale).format(d);
  static String dateTime(DateTime d) =>
      DateFormat.yMMMd(_dateLocale).add_jm().format(d);
  static String shortDateTime(DateTime d) =>
      DateFormat.MMMd(_dateLocale).add_jm().format(d);

  /// Label for a rent period key: 'yyyy-MM' -> month, 'yyyy-MM-dd' -> date.
  static String period(String key) {
    try {
      if (key.length == 7) return monthYearLong(DateFormat('yyyy-MM').parse(key));
      return date(DateFormat('yyyy-MM-dd').parse(key));
    } catch (_) {
      return key;
    }
  }
}
