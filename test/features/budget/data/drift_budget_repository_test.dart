import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/core/time/local_date.dart';
import 'package:pocket_ledger/features/budget/data/drift_budget_repository.dart';
import 'package:pocket_ledger/features/budget/domain/budget_limit.dart';
import 'package:pocket_ledger/features/categories/data/drift_category_repository.dart';
import 'package:pocket_ledger/features/categories/domain/category.dart';

import '../../../helpers/database.dart';
import '../../../helpers/fixtures.dart';

void main() {
  late FakeClock clock;
  late AppDatabase db;
  late DriftBudgetRepository repo;
  final dec = YearMonth(2026, 12);
  final nov = YearMonth(2026, 11);
  Money eur(int major) => Money.major(major, Currency.eur);

  setUp(() async {
    clock = FakeClock();
    db = testDatabase(clock);
    repo = DriftBudgetRepository(db, SequentialIds());
    final categories = DriftCategoryRepository(db);
    await categories.save(category('c1'));
    await categories.save(category('c2', name: 'Fun'));
    await categories.save(
      category('c3', name: 'Salary', kind: EntryKind.income),
    );
  });
  tearDown(() => db.close());

  test('the id depends only on category and month', () {
    final other = DriftBudgetRepository(db, SequentialIds());
    expect(repo.limitId('c1', dec), other.limitId('c1', dec));
    expect(repo.limitId('c1', dec), isNot(repo.limitId('c1', nov)));
    expect(repo.limitId('c1', dec), isNot(repo.limitId('c2', dec)));
  });

  test('sets, replaces and lists limits of a month', () async {
    await repo.setLimit('c1', dec, eur(400));
    clock.advance(const Duration(minutes: 1));
    final result = await repo.setLimit('c1', dec, eur(450));
    await repo.setLimit('c2', nov, eur(50));

    expect(
      result,
      Ok(
        BudgetLimit(
          id: repo.limitId('c1', dec),
          categoryId: 'c1',
          month: dec,
          limit: eur(450),
        ),
      ),
    );
    expect(await repo.watchMonth(dec).first, [result.valueOrNull]);
    expect(await db.select(db.budgetLimits).get(), hasLength(2));
  });

  test('validates the limit and the category', () async {
    expect(
      (await repo.setLimit('c1', dec, eur(0))).failureOrNull,
      const ValidationFailure(ValidationIssue.amountNotPositive),
    );
    expect(
      (await repo.setLimit('nope', dec, eur(5))).failureOrNull,
      const ValidationFailure(ValidationIssue.unknownCategory),
    );
    expect(
      (await repo.setLimit('c3', dec, eur(5))).failureOrNull,
      const ValidationFailure(ValidationIssue.categoryKindMismatch),
    );
  });

  test('removes a limit and can set it again', () async {
    await repo.setLimit('c1', dec, eur(100));
    expect(await repo.removeLimit('c1', dec), const Ok<void>(null));
    expect(await repo.watchMonth(dec).first, isEmpty);
    expect(
      (await repo.removeLimit('c1', dec)).failureOrNull,
      isA<NotFoundFailure>(),
    );

    await repo.setLimit('c1', dec, eur(120));
    expect((await repo.watchMonth(dec).first).single.limit, eur(120));
  });

  test('copies last month without overwriting', () async {
    await repo.setLimit('c1', nov, eur(100));
    await repo.setLimit('c2', nov, eur(30));
    await repo.setLimit('c2', dec, eur(40));

    expect(await repo.copyFromPreviousMonth(dec), const Ok(1));

    final limits = {
      for (final l in await repo.watchMonth(dec).first) l.categoryId: l.limit,
    };
    expect(limits, {'c1': eur(100), 'c2': eur(40)});
    expect(await repo.copyFromPreviousMonth(dec), const Ok(0));
  });
}
