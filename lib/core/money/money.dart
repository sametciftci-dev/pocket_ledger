import 'package:equatable/equatable.dart';

import 'currency.dart';

/// An amount of one currency, as a whole number of minor units.
///
/// Money is never a `double`: 0.1 + 0.2 is not 0.3 in floating point, and
/// totals must add up to the cent. Adding two amounts of different
/// currencies is a programming error and throws; use [MoneyBag] to collect
/// several currencies and convert once at the end.
final class Money extends Equatable implements Comparable<Money> {
  const Money(this.minor, this.currency);

  const Money.zero(this.currency) : minor = 0;

  /// [major] units, for example `Money.major(12, Currency.eur)` is 12.00 €.
  Money.major(int major, this.currency)
    : minor = major * currency.minorPerMajor;

  final int minor;
  final Currency currency;

  bool get isZero => minor == 0;
  bool get isNegative => minor < 0;
  bool get isPositive => minor > 0;

  Money operator +(Money other) => Money(minor + _same(other), currency);
  Money operator -(Money other) => Money(minor - _same(other), currency);
  Money operator -() => Money(-minor, currency);

  Money abs() => minor < 0 ? -this : this;

  /// The amount as a decimal number, for display and charts only.
  double toDouble() => minor / currency.minorPerMajor;

  int _same(Money other) {
    if (other.currency != currency) {
      throw ArgumentError(
        'Cannot combine ${currency.code} and ${other.currency.code}',
      );
    }
    return other.minor;
  }

  @override
  int compareTo(Money other) => minor.compareTo(_same(other));

  @override
  List<Object?> get props => [minor, currency];

  @override
  String toString() {
    final sign = minor < 0 ? '-' : '';
    final abs = minor.abs();
    if (currency.decimals == 0) return '$sign$abs ${currency.code}';
    final per = currency.minorPerMajor;
    final cents = '${abs % per}'.padLeft(currency.decimals, '0');
    return '$sign${abs ~/ per}.$cents ${currency.code}';
  }
}

/// Amounts in several currencies, kept apart until they are converted.
///
/// Sums over accounts or transactions in different currencies end up here,
/// so they stay exact; conversion happens once, with the rates of the day.
final class MoneyBag extends Equatable {
  MoneyBag([Map<Currency, int> amounts = const {}])
    : amounts = Map.unmodifiable({
        for (final MapEntry(:key, :value) in amounts.entries)
          if (value != 0) key: value,
      });

  factory MoneyBag.of(Iterable<Money> items) {
    final sums = <Currency, int>{};
    for (final m in items) {
      sums[m.currency] = (sums[m.currency] ?? 0) + m.minor;
    }
    return MoneyBag(sums);
  }

  static final empty = MoneyBag();

  /// Minor units per currency. Zero amounts are left out.
  final Map<Currency, int> amounts;

  bool get isEmpty => amounts.isEmpty;

  Iterable<Money> get items =>
      amounts.entries.map((e) => Money(e.value, e.key));

  Money operator [](Currency currency) =>
      Money(amounts[currency] ?? 0, currency);

  MoneyBag operator +(MoneyBag other) {
    final sums = Map.of(amounts);
    for (final MapEntry(:key, :value) in other.amounts.entries) {
      sums[key] = (sums[key] ?? 0) + value;
    }
    return MoneyBag(sums);
  }

  MoneyBag add(Money money) => this + MoneyBag({money.currency: money.minor});

  @override
  List<Object?> get props => [amounts];

  @override
  String toString() => 'MoneyBag(${items.join(', ')})';
}
