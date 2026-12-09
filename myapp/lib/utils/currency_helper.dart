import 'package:myapp/utils/app_format.dart';

/// Thin wrapper kept for existing call sites; formatting is region-aware via
/// [AppFormat] (grouping, symbol position, per-currency decimals).
class CurrencyHelper {
  static String getSymbol(String? code) => AppFormat.currencySymbol(code);

  static String format(double amount, String? code) =>
      AppFormat.money(amount, currency: code);

  static String formatNoDecimal(double amount, String? code) =>
      AppFormat.money(amount, currency: code, noDecimals: true);
}
