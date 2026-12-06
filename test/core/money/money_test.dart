import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/exchange_rates.dart';
import 'package:pocket_ledger/core/money/money.dart';

void main() {
  group('Currency', () {
    test('knows minor units', () {
      expect(Currency.eur.minorPerMajor, 100);
      expect(Currency.jpy.minorPerMajor, 1);
    });

    test('parses codes', () {
      expect(Currency.fromCode('TRY'), Currency.try_);
      expect(() => Currency.fromCode('XYZ'), throwsFormatException);
    });
  });

  group('Money', () {
    const eur = Currency.eur;

    test('adds exactly where doubles do not', () {
      // 0.1 + 0.2 in cents.
      expect(const Money(10, eur) + const Money(20, eur), const Money(30, eur));
      expect(0.1 + 0.2 == 0.3, isFalse);
    });

    test('arithmetic and sign', () {
      final a = Money.major(12, eur);
      expect(a.minor, 1200);
      expect(-a, const Money(-1200, eur));
      expect(a - Money.major(20, eur), const Money(-800, eur));
      expect((-a).abs(), a);
      expect(a.isPositive, isTrue);
      expect((-a).isNegative, isTrue);
      expect(const Money.zero(eur).isZero, isTrue);
      expect(a.toDouble(), 12.0);
      expect(a.compareTo(Money.major(13, eur)), -1);
    });

    test('refuses to mix currencies', () {
      expect(
        () => const Money(1, Currency.eur) + const Money(1, Currency.usd),
        throwsArgumentError,
      );
    });

    test('prints with the right number of decimals', () {
      expect('${const Money(-1205, Currency.eur)}', '-12.05 EUR');
      expect('${const Money(7, Currency.usd)}', '0.07 USD');
      expect('${const Money(1500, Currency.jpy)}', '1500 JPY');
    });
  });

  group('MoneyBag', () {
    test('sums per currency and drops zeros', () {
      final bag = MoneyBag.of(const [
        Money(100, Currency.eur),
        Money(250, Currency.usd),
        Money(-100, Currency.eur),
      ]);
      expect(bag.amounts, {Currency.usd: 250});
      expect(bag[Currency.eur], const Money(0, Currency.eur));
      expect(bag.isEmpty, isFalse);
      expect(MoneyBag.empty.isEmpty, isTrue);
    });

    test('adds bags and single amounts', () {
      final a = MoneyBag({Currency.eur: 100});
      final b = MoneyBag({Currency.eur: 50, Currency.gbp: 10});
      expect(
        (a + b).add(const Money(5, Currency.gbp)),
        MoneyBag({Currency.eur: 150, Currency.gbp: 15}),
      );
      expect('$a', 'MoneyBag(1.00 EUR)');
    });
  });

  group('ExchangeRates', () {
    final rates = ExchangeRates(
      base: Currency.eur,
      date: '2026-12-04',
      rates: const {Currency.usd: 1.05, Currency.jpy: 160, Currency.gbp: 0.83},
    );

    test('includes the base at 1', () {
      expect(rates.rates[Currency.eur], 1.0);
      expect(rates.supports(Currency.try_), isFalse);
    });

    test('converts from, to and across the base', () {
      expect(
        rates.convert(Money.major(100, Currency.eur), Currency.usd),
        const Money(10500, Currency.usd),
      );
      expect(
        rates.convert(const Money(10500, Currency.usd), Currency.eur),
        const Money(10000, Currency.eur),
      );
      // 10.00 USD -> 9.5238 EUR -> 1523.8 JPY, rounded to whole yen.
      expect(
        rates.convert(const Money(1000, Currency.usd), Currency.jpy),
        const Money(1524, Currency.jpy),
      );
      final same = Money.major(3, Currency.gbp);
      expect(rates.convert(same, Currency.gbp), same);
    });

    test('fails clearly for a missing rate', () {
      expect(
        () => rates.convert(Money.major(1, Currency.try_), Currency.eur),
        throwsArgumentError,
      );
    });

    test('totals a bag in one currency', () {
      final bag = MoneyBag({Currency.eur: 1000, Currency.usd: 1050});
      expect(rates.total(bag, Currency.eur), const Money(2000, Currency.eur));
      expect(
        rates.total(MoneyBag.empty, Currency.usd),
        const Money.zero(Currency.usd),
      );
    });

    test('can be marked stale', () {
      expect(rates.isStale, isFalse);
      final stale = rates.asStale();
      expect(stale.isStale, isTrue);
      expect(stale.rates, rates.rates);
    });
  });
}
