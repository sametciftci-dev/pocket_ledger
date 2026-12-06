import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/time/local_date.dart';

import '../../helpers/sample_ledger.dart';
import '../../helpers/test_app.dart';
import '../../helpers/wait.dart';

void main() {
  late TestApp app;

  setUp(() async {
    app = TestApp();
    await seedSample(app);
  });
  tearDown(() => app.close());

  test('spending by category, largest first, in the main currency', () async {
    final cubit = app.blocs.insights(Currency.eur);
    await cubit.start();
    final s = await until(cubit, (s) => !s.loading);

    expect(s.slices.map((x) => (x.category?.id, x.amount)), [
      ('food', Money.major(80, Currency.eur)),
      ('fun', Money.major(10, Currency.eur)),
    ]);
    expect(s.totalExpense!.amount, Money.major(90, Currency.eur));
    expect(s.missingRates, isFalse);
    expect(s.isEmpty, isFalse);
    await cubit.close();
  });

  test('six months of totals and one value per day', () async {
    final cubit = app.blocs.insights(Currency.eur);
    await cubit.start();
    final s = await until(cubit, (s) => !s.loading);

    expect(s.months.map((m) => m.month), [
      for (var i = 5; i >= 0; i--) YearMonth(2026, 12).addMonths(-i),
    ]);
    expect(s.months.last.income, Money.major(1000, Currency.eur));
    expect(s.months[4].expense, Money.major(80, Currency.eur));
    expect(s.months.first.expense.isZero, isTrue);

    expect(s.daily, hasLength(31));
    expect(s.daily[2], Money.major(50, Currency.eur));
    expect(s.daily[4], Money.major(40, Currency.eur));
    expect(s.daily[0].isZero, isTrue);
    await cubit.close();
  });

  test('shows another month', () async {
    final cubit = app.blocs.insights(Currency.eur);
    await cubit.start();
    await until(cubit, (s) => !s.loading);
    await cubit.showMonth(YearMonth(2026, 11));
    final s = await until(
      cubit,
      (s) => s.month == YearMonth(2026, 11) && !s.loading,
    );
    expect(s.daily, hasLength(30));
    expect(s.slices.single.amount, Money.major(80, Currency.eur));
    await cubit.close();
  });

  test('marks amounts it could not convert', () async {
    app.rates.available = false;
    final cubit = app.blocs.insights(Currency.eur);
    await cubit.start();
    final s = await until(cubit, (s) => !s.loading);
    expect(s.missingRates, isTrue);
    expect(s.slices.map((x) => x.category?.id), ['food']);
    await cubit.close();
  });

  test('is empty without spending', () async {
    final empty = TestApp();
    final cubit = empty.blocs.insights(Currency.eur);
    await cubit.start();
    final s = await until(cubit, (s) => !s.loading);
    expect(s.isEmpty, isTrue);
    await cubit.close();
    await empty.close();
  });

  test('converts again for a new main currency', () async {
    final cubit = app.blocs.insights(Currency.eur);
    await cubit.start();
    await until(cubit, (s) => !s.loading);
    cubit.setMainCurrency(Currency.usd);
    expect(cubit.state.totalExpense!.amount.currency, Currency.usd);
    await cubit.close();
  });
}
