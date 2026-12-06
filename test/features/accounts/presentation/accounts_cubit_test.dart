import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/features/accounts/domain/account.dart';
import 'package:pocket_ledger/features/accounts/presentation/accounts_cubit.dart';

import '../../../helpers/sample_ledger.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/wait.dart';

void main() {
  late TestApp app;
  late AccountsCubit cubit;

  setUp(() async {
    app = TestApp();
    await seedSample(app);
    cubit = app.blocs.accountList(Currency.eur);
    await cubit.start();
  });
  tearDown(() async {
    await cubit.close();
    await app.close();
  });

  test('lists balances and their total in the main currency', () async {
    final s = await until(cubit, (s) => !s.loading);
    expect(s.balances.map((b) => (b.account.id, b.balance)), [
      ('eur', Money.major(940, Currency.eur)),
      ('usd', const Money(-1100, Currency.usd)),
    ]);
    // 940 EUR - 11 USD / 1.10.
    expect(s.total!.amount, Money.major(930, Currency.eur));
    expect(s.total!.converted, isTrue);
  });

  test('adds an account', () async {
    await until(cubit, (s) => !s.loading);
    final failure = await cubit.save(
      name: 'Savings',
      type: AccountType.cash,
      currency: Currency.gbp,
      openingBalanceMinor: 8500,
    );
    expect(failure, isNull);
    final s = await until(cubit, (s) => s.balances.length == 3);
    final savings = s.balances.firstWhere((b) => b.account.name == 'Savings');
    expect(savings.balance, const Money(8500, Currency.gbp));
    // 85 GBP at 0.85 = 100 EUR.
    expect(s.total!.amount, Money.major(1030, Currency.eur));
  });

  test('returns the validation failure for the form', () async {
    expect(
      await cubit.save(
        name: '  ',
        type: AccountType.card,
        currency: Currency.eur,
        openingBalanceMinor: 0,
      ),
      const ValidationFailure(ValidationIssue.nameEmpty),
    );
    expect(
      await cubit.save(
        id: 'eur',
        name: 'Card',
        type: AccountType.card,
        currency: Currency.usd,
        openingBalanceMinor: 0,
      ),
      const ValidationFailure(ValidationIssue.currencyMismatch),
    );
  });

  test('archived accounts stay listed but leave the total', () async {
    final s = await until(cubit, (s) => !s.loading);
    final travel = s.balances.last.account;
    expect(await cubit.setArchived(travel, archived: true), isNull);
    final after = await until(cubit, (s) => s.balances.last.account.archived);
    expect(after.total!.amount, Money.major(940, Currency.eur));
    expect(after.total!.converted, isFalse);
  });

  test('deletes an account', () async {
    await until(cubit, (s) => !s.loading);
    expect(await cubit.delete('usd'), isNull);
    await until(cubit, (s) => s.balances.length == 1);
    expect(await cubit.delete('usd'), isA<NotFoundFailure>());
  });

  test('converts again for a new main currency', () async {
    await until(cubit, (s) => !s.loading);
    cubit.setMainCurrency(Currency.usd);
    expect(cubit.state.total!.amount.currency, Currency.usd);
  });
}
