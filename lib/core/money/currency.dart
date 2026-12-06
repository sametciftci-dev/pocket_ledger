/// The currencies the app supports: those with daily reference rates from
/// the European Central Bank, which the exchange rate source publishes.
enum Currency {
  eur('EUR', 2),
  usd('USD', 2),
  gbp('GBP', 2),
  chf('CHF', 2),
  try_('TRY', 2),
  pln('PLN', 2),
  sek('SEK', 2),
  jpy('JPY', 0);

  const Currency(this.code, this.decimals);

  /// ISO 4217 code.
  final String code;

  /// Digits after the decimal point; amounts are stored in units of
  /// 10^-decimals (cents for EUR, whole yen for JPY).
  final int decimals;

  /// Minor units in one major unit: 100 for EUR, 1 for JPY.
  int get minorPerMajor => _pow10(decimals);

  /// The currency with ISO code [code]. Throws a [FormatException] for an
  /// unsupported code.
  static Currency fromCode(String code) => values.firstWhere(
    (c) => c.code == code,
    orElse: () => throw FormatException('Unsupported currency', code),
  );
}

int _pow10(int n) {
  var r = 1;
  for (var i = 0; i < n; i++) {
    r *= 10;
  }
  return r;
}
