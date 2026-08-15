import 'package:intl/intl.dart';

/// Formatting helpers for financial figures.
///
/// Figures are always shown in the account's own currency, exactly as
/// reported by Myfxbook — [localeStyle] only changes how the number is
/// *punctuated* (thousand/decimal separators), it never converts values
/// between currencies.
class Formatters {
  Formatters._();

  static String _locale(String localeStyle) => localeStyle == 'id' ? 'id_ID' : 'en_US';

  static String currency(double value, String currencyCode, String localeStyle) {
    try {
      final fmt = NumberFormat.currency(
        locale: _locale(localeStyle),
        name: currencyCode,
        symbol: '${currencyCode.isEmpty ? '' : '$currencyCode '}',
        decimalDigits: 2,
      );
      return fmt.format(value);
    } catch (_) {
      return '${value.toStringAsFixed(2)} $currencyCode';
    }
  }

  static String number(double value, String localeStyle, {int decimals = 2}) {
    final fmt = NumberFormat.decimalPatternDigits(
      locale: _locale(localeStyle),
      decimalDigits: decimals,
    );
    return fmt.format(value);
  }

  static String percent(double value, {int decimals = 2}) {
    final sign = value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(decimals)}%';
  }

  static String pips(double value, {int decimals = 1}) {
    final sign = value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(decimals)} pips';
  }

  static String date(DateTime? dt, {String pattern = 'dd MMM yyyy'}) {
    if (dt == null) return '-';
    return DateFormat(pattern).format(dt);
  }

  static String dateTime(DateTime? dt) {
    if (dt == null) return '-';
    return DateFormat('dd MMM yyyy, HH:mm').format(dt);
  }
}
