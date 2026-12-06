import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/presentation/converted_total.dart';

import '../../helpers/fake_rates.dart';

void main() {
  final bag = MoneyBag.of(const [
    Money(10000, Currency.eur),
    Money(1100, Currency.usd),
  ]);

  test('converts every currency and marks the total as converted', () {
    final t = ConvertedTotal.of(bag, Currency.eur, FakeRates.rates);
    expect(t.amount, const Money(11000, Currency.eur));
    expect(t.converted, isTrue);
    expect(t.missing, isFalse);
  });

  test('without rates counts only the target currency', () {
    final t = ConvertedTotal.of(bag, Currency.eur, null);
    expect(t.amount, const Money(10000, Currency.eur));
    expect(t.missing, isTrue);
    expect(t.converted, isFalse);
  });

  test('a single currency needs no rates', () {
    final t = ConvertedTotal.of(
      MoneyBag.of(const [Money(500, Currency.eur)]),
      Currency.eur,
      null,
    );
    expect(t, const ConvertedTotal(Money(500, Currency.eur)));
  });
}
