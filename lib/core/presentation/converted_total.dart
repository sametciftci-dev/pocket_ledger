import 'package:equatable/equatable.dart';

import '../money/currency.dart';
import '../money/exchange_rates.dart';
import '../money/money.dart';

/// A sum over several currencies shown in one.
final class ConvertedTotal extends Equatable {
  const ConvertedTotal(
    this.amount, {
    this.missing = false,
    this.converted = false,
  });

  /// Converts [bag] to [to] with [rates]. Without rates, only the part
  /// already in [to] is counted and [missing] is set, so the UI can say
  /// that other currencies are left out.
  factory ConvertedTotal.of(MoneyBag bag, Currency to, ExchangeRates? rates) {
    final others = bag.amounts.keys.any((c) => c != to);
    if (rates == null) {
      return ConvertedTotal(bag[to], missing: others);
    }
    return ConvertedTotal(rates.total(bag, to), converted: others);
  }

  final Money amount;

  /// Some amounts could not be converted and are not included.
  final bool missing;

  /// Some amounts were converted with exchange rates, so the total is
  /// approximate.
  final bool converted;

  @override
  List<Object?> get props => [amount, missing, converted];
}
