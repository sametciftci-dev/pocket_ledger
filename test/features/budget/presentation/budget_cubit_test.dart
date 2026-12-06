import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/time/local_date.dart';
import 'package:pocket_ledger/features/budget/presentation/budget_cubit.dart';
import 'package:pocket_ledger/features/categories/domain/category.dart';

import '../../../helpers/sample_ledger.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/wait.dart';

void main() {
  late TestApp app;
  late BudgetCubit cubit;

  setUp(() async {
    app = TestApp();
    await seedSample(app);
    cubit = app.blocs.budget(Currency.eur);
    await cubit.start();
  });
  tearDown(() async {
    await cubit.close();
    await app.close();
  });

  Money? limitOf(BudgetState s, String id) =>
      s.overview!.items.firstWhere((i) => i.category.id == id).limit;

  test("shows this month's limits and spending", () async {
    final s = await until(cubit, (s) => !s.loading);
    expect(s.month, YearMonth(2026, 12));
    final items = s.overview!.items;
    expect(items.map((i) => i.category.id), ['food', 'fun']);
    expect(items.first.spent.amount, Money.major(80, Currency.eur));
    expect(items.first.limit, Money.major(200, Currency.eur));
    expect(s.categories, hasLength(3));
  });

  test('sets, changes and removes a limit', () async {
    await until(cubit, (s) => !s.loading);
    expect(await cubit.setLimit('fun', Money.major(50, Currency.eur)), isNull);
    await until(cubit, (s) => limitOf(s, 'fun') != null);

    expect(await cubit.setLimit('fun', Money.major(60, Currency.eur)), isNull);
    await until(
      cubit,
      (s) => limitOf(s, 'fun') == Money.major(60, Currency.eur),
    );

    expect(await cubit.removeLimit('fun'), isNull);
    await until(cubit, (s) => limitOf(s, 'fun') == null);

    expect(
      await cubit.setLimit('fun', const Money(0, Currency.eur)),
      const ValidationFailure(ValidationIssue.amountNotPositive),
    );
  });

  test('moves between months and copies last month', () async {
    await until(cubit, (s) => !s.loading);
    await cubit.showMonth(YearMonth(2027, 1));
    var s = await until(
      cubit,
      (s) => s.month == YearMonth(2027, 1) && !s.loading,
    );
    expect(s.overview!.hasLimits, isFalse);

    expect(await cubit.copyFromPreviousMonth(), const Ok(1));
    s = await until(cubit, (s) => s.overview!.hasLimits);
    expect(limitOf(s, 'food'), Money.major(200, Currency.eur));
    expect(await cubit.copyFromPreviousMonth(), const Ok(0));
  });

  test('adds, renames and deletes categories', () async {
    await until(cubit, (s) => !s.loading);
    expect(
      await cubit.saveCategory(
        name: 'Pets',
        kind: EntryKind.expense,
        icon: 'pets',
        colorIndex: 3,
      ),
      isNull,
    );
    var s = await until(cubit, (s) => s.categories.length == 4);
    final pets = s.categories.firstWhere((c) => c.name == 'Pets');

    expect(
      await cubit.saveCategory(
        id: pets.id,
        name: 'Animals',
        kind: EntryKind.expense,
        icon: 'pets',
        colorIndex: 3,
      ),
      isNull,
    );
    s = await until(cubit, (s) => s.categories.any((c) => c.name == 'Animals'));

    expect(await cubit.deleteCategory(pets.id), isNull);
    await until(cubit, (s) => s.categories.length == 3);

    expect(
      await cubit.saveCategory(
        name: '',
        kind: EntryKind.expense,
        icon: 'other',
        colorIndex: 0,
      ),
      const ValidationFailure(ValidationIssue.nameEmpty),
    );
  });

  test('converts limits shown in the main currency again', () async {
    await until(cubit, (s) => !s.loading);
    cubit.setMainCurrency(Currency.usd);
    final s = await until(cubit, (s) => s.mainCurrency == Currency.usd);
    // Limits keep their own currency; the totals switch.
    expect(s.overview!.totalLimit.amount.currency, Currency.usd);
  });
}
