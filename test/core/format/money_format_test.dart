import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/format/money_format.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';

void main() {
  const eur = Currency.eur;

  group('MoneyFormat', () {
    test('formats in the conventions of the locale', () {
      expect(MoneyFormat('en').format(const Money(123450, eur)), '€1,234.50');
      expect(MoneyFormat('de').format(const Money(123450, eur)), '1.234,50 €');
      expect(
        MoneyFormat('en').format(const Money(1234, Currency.jpy)),
        '¥1,234',
      );
    });

    test('uses a real minus sign, and a plus when signed', () {
      final f = MoneyFormat('en');
      expect(f.format(const Money(-1250, eur)), '−€12.50');
      expect(f.format(const Money(1250, eur), signed: true), '+€12.50');
      expect(f.format(const Money(0, eur), signed: true), '€0.00');
    });

    test('shortens large amounts when compact', () {
      expect(
        MoneyFormat('en').format(const Money(120000000, eur), compact: true),
        '€1.2M',
      );
    });

    test('gives the currency symbol', () {
      expect(MoneyFormat('en').symbol(eur), '€');
      expect(MoneyFormat('en').symbol(Currency.usd), r'$');
    });
  });

  group('parseAmount', () {
    test('reads a decimal comma or point', () {
      expect(parseAmount('12.50', eur), 1250);
      expect(parseAmount('12,50', eur), 1250);
      expect(parseAmount('1,5', eur), 150);
      expect(parseAmount('12', eur), 1200);
      expect(parseAmount('0,05', eur), 5);
      expect(parseAmount(',5', eur), 50);
    });

    test('treats a separator with three digits after it as thousands', () {
      expect(parseAmount('1.234', eur), 123400);
      expect(parseAmount('1,234', eur), 123400);
      expect(parseAmount('1.234,56', eur), 123456);
      expect(parseAmount('1,234.56', eur), 123456);
      expect(parseAmount('1 234,56', eur), 123456);
    });

    test('has no decimals for yen', () {
      expect(parseAmount('1500', Currency.jpy), 1500);
      expect(parseAmount('1.500', Currency.jpy), 1500);
    });

    test('rejects anything else', () {
      expect(parseAmount('', eur), isNull);
      expect(parseAmount('  ', eur), isNull);
      expect(parseAmount('abc', eur), isNull);
      expect(parseAmount('-5', eur), isNull);
      expect(parseAmount('.', eur), isNull);
      expect(parseAmount('12345678901234', eur), isNull);
    });
  });

  test('editableAmount writes the amount as it is typed back', () {
    expect(editableAmount(const Money(123450, eur), 'en'), '1234.50');
    expect(editableAmount(const Money(123450, eur), 'de'), '1234,50');
    expect(editableAmount(const Money(-500, eur), 'en'), '5.00');
    expect(editableAmount(const Money(1500, Currency.jpy), 'en'), '1500');
    for (final (minor, locale) in [(99, 'en'), (123456, 'de'), (7, 'tr')]) {
      final text = editableAmount(Money(minor, eur), locale);
      expect(parseAmount(text, eur), minor, reason: '$locale $text');
    }
  });
}
