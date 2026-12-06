import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/core/time/local_date.dart';
import 'package:pocket_ledger/features/accounts/data/drift_account_repository.dart';
import 'package:pocket_ledger/features/budget/data/drift_budget_repository.dart';
import 'package:pocket_ledger/features/categories/data/drift_category_repository.dart';
import 'package:pocket_ledger/features/categories/domain/category.dart';
import 'package:pocket_ledger/features/transactions/data/drift_transaction_repository.dart';

import '../../../helpers/database.dart';
import '../../../helpers/fixtures.dart';

void main() {
  late AppDatabase db;
  late DriftCategoryRepository repo;

  setUp(() {
    db = testDatabase(FakeClock());
    repo = DriftCategoryRepository(db);
  });
  tearDown(() => db.close());

  test('saves, lists by name and filters by kind', () async {
    await repo.save(category('c1', name: 'rent'));
    await repo.save(category('c2', name: ' Bonus ', kind: EntryKind.income));
    await repo.save(category('c3', name: 'Coffee'));

    final all = await repo.watchCategories().first;
    expect(all.map((c) => c.name), ['Bonus', 'Coffee', 'rent']);
    final income = await repo.watchCategories(kind: EntryKind.income).first;
    expect(income.single.id, 'c2');
    expect(await repo.getCategories(), all);
    expect(await repo.getCategories(kind: EntryKind.income), income);
    expect(await repo.getById('c3'), Ok(category('c3', name: 'Coffee')));
  });

  test('validates the name and keeps the kind', () async {
    expect(
      (await repo.save(category('c1', name: ''))).failureOrNull,
      const ValidationFailure(ValidationIssue.nameEmpty),
    );
    expect(
      (await repo.save(category('c1', name: 'x' * 31))).failureOrNull,
      const ValidationFailure(ValidationIssue.nameTooLong),
    );
    await repo.save(category('c1'));
    expect(
      (await repo.save(category('c1', kind: EntryKind.income))).failureOrNull,
      const ValidationFailure(ValidationIssue.categoryKindMismatch),
    );
    final renamed = await repo.save(category('c1').copyWith(name: 'Food'));
    expect(renamed.valueOrNull?.name, 'Food');
  });

  test('delete keeps transactions and removes budget limits', () async {
    await repo.save(category('c1'));
    await DriftAccountRepository(db).save(account('a1'));
    final transactions = DriftTransactionRepository(db);
    await transactions.save(tx('t1'));
    final budgets = DriftBudgetRepository(db, SequentialIds());
    final month = YearMonth(2026, 12);
    await budgets.setLimit('c1', month, Money.major(100, Currency.eur));

    expect(await repo.delete('c1'), const Ok<void>(null));

    expect(
      await repo.getById('c1'),
      const Err<Object>(NotFoundFailure('categories', 'c1')),
    );
    expect((await transactions.getById('t1')).valueOrNull?.categoryId, 'c1');
    expect(await budgets.watchMonth(month).first, isEmpty);
    final queued = await db.select(db.outbox).get();
    expect(queued.map((o) => o.entity), contains('budget_limits'));
    expect(
      await repo.delete('c1'),
      const Err<void>(NotFoundFailure('categories', 'c1')),
    );
  });
}
