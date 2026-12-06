import 'package:intl/intl.dart';

import '../money/currency.dart';
import '../money/money.dart';

/// Formats and parses amounts for a locale.
class MoneyFormat {
  MoneyFormat(this.locale);

  final String locale;

  final _formats = <(Currency, bool), NumberFormat>{};

  NumberFormat _format(Currency c, bool compact) => _formats.putIfAbsent(
    (c, compact),
    () {
      if (compact) {
        return NumberFormat.compactSimpleCurrency(locale: locale, name: c.code);
      }
      return NumberFormat.simpleCurrency(
        locale: locale,
        name: c.code,
        decimalDigits: c.decimals,
      );
    },
  );

  /// `€12.50` in English, `12,50 €` in German.
  ///
  /// With [signed], positive amounts get a plus sign and negative ones a
  /// real minus sign (U+2212), as in "−€12.50". [compact] shortens large
  /// amounts for chart axes: `€1.2K`.
  String format(Money money, {bool signed = false, bool compact = false}) {
    final text = _format(
      money.currency,
      compact,
    ).format(money.abs().toDouble());
    if (money.isNegative) return '−$text';
    if (signed && money.isPositive) return '+$text';
    return text;
  }

  /// The currency symbol, such as `€` or `TRY`.
  String symbol(Currency c) => _format(c, false).currencySymbol;
}

/// Reads an amount the user typed, in minor units of [currency], or `null`
/// if it is not a positive-or-zero number.
///
/// Accepts both `12.50` and `12,50`, and thousands separators in either
/// style (`1.234,50`, `1,234.50`, `1 234,50`). The last `.` or `,` is the
/// decimal separator if at most [Currency.decimals] digits follow it;
/// otherwise it separates thousands. So `1.234` is 1234 and `1,5` is 1.50,
/// whatever the locale, which matches how people type in English, German
/// and Turkish.
int? parseAmount(String input, Currency currency) {
  final s = input.replaceAll(RegExp(r'[\s   ]'), '');
  if (s.isEmpty || !RegExp(r'^[0-9.,]+$').hasMatch(s)) return null;

  final last = s.lastIndexOf(RegExp('[.,]'));
  var whole = s;
  var fraction = '';
  if (last >= 0) {
    final after = s.substring(last + 1);
    if (after.length <= currency.decimals) {
      whole = s.substring(0, last);
      fraction = after;
    }
  }
  whole = whole.replaceAll(RegExp('[.,]'), '');
  if (whole.isEmpty && fraction.isEmpty) return null;
  if (whole.length > 13) return null;

  final major = whole.isEmpty ? 0 : int.parse(whole);
  final padded = fraction.padRight(currency.decimals, '0');
  final minor = padded.isEmpty ? 0 : int.parse(padded);
  return major * currency.minorPerMajor + minor;
}

/// The amount as the user would type it back: `12.50` or `12,50`, without
/// symbol or thousands separators. Used to fill the editor.
String editableAmount(Money money, String locale) {
  final format = NumberFormat.decimalPatternDigits(
    locale: locale,
    decimalDigits: money.currency.decimals,
  )..turnOffGrouping();
  return format.format(money.abs().toDouble());
}
