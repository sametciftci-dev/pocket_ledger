import 'package:equatable/equatable.dart';

import 'currency.dart';
import 'money.dart';

/// Reference rates for one day: how many units of each currency one unit of
/// [base] buys.
final class ExchangeRates extends Equatable {
  ExchangeRates({
    required this.base,
    required this.date,
    required Map<Currency, double> rates,
    this.isStale = false,
  }) : rates = Map.unmodifiable({...rates, base: 1.0});

  final Currency base;

  /// The day the rates were published, as `yyyy-mm-dd`.
  final String date;

  final Map<Currency, double> rates;

  /// True when these are cached rates that could not be refreshed. The UI
  /// says "rates from" and the date.
  final bool isStale;

  bool supports(Currency currency) => rates.containsKey(currency);

  /// [money] in [to], rounded half away from zero to the minor unit of [to].
  ///
  /// Throws an [ArgumentError] if a rate is missing.
  Money convert(Money money, Currency to) {
    if (money.currency == to) return money;
    final from = rates[money.currency];
    final target = rates[to];
    if (from == null || target == null) {
      throw ArgumentError('No rate for ${money.currency.code} or ${to.code}');
    }
    final major = money.toDouble() / from * target;
    return Money((major * to.minorPerMajor).round(), to);
  }

  /// The sum of [bag] in [to]. Each currency is converted once, then added.
  Money total(MoneyBag bag, Currency to) =>
      bag.items.fold(Money.zero(to), (sum, m) => sum + convert(m, to));

  ExchangeRates asStale() =>
      ExchangeRates(base: base, date: date, rates: rates, isStale: true);

  @override
  List<Object?> get props => [base, date, rates, isStale];
}
