import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/time/local_date.dart';
import 'package:pocket_ledger/features/budget/domain/budget_limit.dart';
import 'package:pocket_ledger/features/budget/domain/budget_progress.dart';
import 'package:pocket_ledger/features/categories/domain/category.dart';
import 'package:pocket_ledger/features/transactions/domain/totals.dart';

import '../../../helpers/fake_rates.dart';
import '../../../helpers/fixtures.dart';

void main() {
  final month = YearMonth(2026, 12);
  BudgetLimit limit(String categoryId, int major) => BudgetLimit(
    id: 'l-$categoryId',
    categoryId: categoryId,
    month: month,
    limit: Money.major(major, Currency.eur),
  );
  CategoryTotal spent(String categoryId, List<Money> amounts) =>
      CategoryTotal(categoryId, MoneyBag.of(amounts));

  final categories = [
    category('food', name: 'Food'),
    category('fun', name: 'Fun'),
    category('travel', name: 'Travel'),
    category('misc', name: 'Misc'),
    category('salary', name: 'Salary', kind: EntryKind.income),
  ];

  BudgetOverview build({bool rates = true}) => BudgetOverview.build(
    categories: categories,
    limits: [limit('food', 400), limit('fun', 100), limit('travel', 200)],
    spending: [
      spent('food', [const Money(20000, Currency.eur)]),
      spent('fun', [const Money(12000, Currency.eur)]),
      spent('travel', [
        const Money(10000, Currency.eur),
        const Money(7700, Currency.usd),
      ]),
      spent('misc', [const Money(3000, Currency.eur)]),
    ],
    rates: rates ? FakeRates.rates : null,
    mainCurrency: Currency.eur,
  );

  test('lists expense categories, the closest to their limit first', () {
    final o = build();
    expect(o.items.map((i) => i.category.id), [
      'fun',
      'travel',
      'food',
      'misc',
    ]);
    expect(o.hasLimits, isTrue);
  });

  test('converts spending in other currencies to the limit currency', () {
    final travel = build().items.firstWhere((i) => i.category.id == 'travel');
    // 100 EUR + 77 USD at 1.10 = 170 EUR.
    expect(travel.spent.amount, Money.major(170, Currency.eur));
    expect(travel.spent.converted, isTrue);
    expect(travel.ratio, closeTo(0.85, 1e-9));
    expect(travel.isWarning, isTrue);
    expect(travel.isOver, isFalse);
    expect(travel.left, Money.major(30, Currency.eur));
  });

  test('flags categories over their limit', () {
    final fun = build().items.first;
    expect(fun.isOver, isTrue);
    expect(fun.isWarning, isFalse);
    expect(fun.left, Money.major(-20, Currency.eur));
  });

  test('categories without a limit have no ratio', () {
    final misc = build().items.last;
    expect(misc.limit, isNull);
    expect(misc.ratio, 0);
    expect(misc.left, isNull);
    expect(misc.isWarning || misc.isOver, isFalse);
  });

  test('totals only the categories with a limit', () {
    final o = build();
    expect(o.totalLimit.amount, Money.major(700, Currency.eur));
    expect(o.totalSpent.amount, Money.major(490, Currency.eur));
    expect(o.ratio, closeTo(0.7, 1e-9));
  });

  test('without rates leaves other currencies out and says so', () {
    final travel = build(rates: false).items
        .firstWhere((i) => i.category.id == 'travel');
    expect(travel.spent.amount, Money.major(100, Currency.eur));
    expect(travel.spent.missing, isTrue);
  });

  test('has no limits for a month without any', () {
    final o = BudgetOverview.build(
      categories: categories,
      limits: const [],
      spending: const [],
      rates: null,
      mainCurrency: Currency.eur,
    );
    expect(o.hasLimits, isFalse);
    expect(o.ratio, 0);
  });
}
