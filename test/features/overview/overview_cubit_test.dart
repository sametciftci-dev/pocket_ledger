import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/features/overview/presentation/overview_cubit.dart';

import '../../helpers/fake_rates.dart';
import '../../helpers/sample_ledger.dart';
import '../../helpers/test_app.dart';

void main() {
  late TestApp app;

  setUp(() async {
    app = TestApp();
    await seedSample(app);
  });
  tearDown(() => app.close());

  Future<OverviewState> loaded(OverviewCubit cubit) async {
    await cubit.start();
    return cubit.stream.firstWhere((s) => !s.loading);
  }

  test('sums the month in the main currency', () async {
    final cubit = app.blocs.overview(Currency.eur);
    final s = await loaded(cubit);

    expect(s.income!.amount, Money.major(1000, Currency.eur));
    // 50 + 30 EUR and 11 USD at 1.10 = 90 EUR.
    expect(s.expense!.amount, Money.major(90, Currency.eur));
    expect(s.expense!.converted, isTrue);
    expect(s.net, Money.major(910, Currency.eur));
    expect(s.usesRates, isTrue);
    // 100 + 1000 - 80 - 80 EUR, and -11 USD.
    expect(s.balance!.amount, Money.major(930, Currency.eur));
    expect(s.accountCount, 2);
    expect(s.budget!.hasLimits, isTrue);
    expect(s.recent.map((i) => i.transaction.id), [
      'fun1',
      'food2',
      'food1',
      'pay1',
      'food0',
    ]);
    await cubit.close();
  });

  test('updates when a transaction is deleted', () async {
    final cubit = app.blocs.overview(Currency.eur);
    await loaded(cubit);
    // Totals and the list are separate queries; wait until both caught up.
    final next = cubit.stream.firstWhere(
      (s) =>
          s.expense!.amount == Money.major(10, Currency.eur) &&
          s.recent.length == 3,
    );
    await app.transactions.delete('food1');
    await app.transactions.delete('food2');
    await next;
    await cubit.close();
  });

  test('converts again when the main currency changes', () async {
    final cubit = app.blocs.overview(Currency.eur);
    await loaded(cubit);
    cubit.setMainCurrency(Currency.usd);
    expect(cubit.state.income!.amount, Money.major(1100, Currency.usd));
    await cubit.close();
  });

  test('without rates leaves other currencies out', () async {
    app.rates.available = false;
    final cubit = app.blocs.overview(Currency.eur);
    final s = await loaded(cubit);
    expect(s.expense!.amount, Money.major(80, Currency.eur));
    expect(s.expense!.missing, isTrue);
    expect(s.rates, isNull);
    await cubit.close();
  });

  test('stale rates are passed on for the note', () async {
    app.rates.stale = true;
    final cubit = app.blocs.overview(Currency.eur);
    final s = await loaded(cubit);
    expect(s.rates, FakeRates.rates.asStale());
    await cubit.close();
  });
}
