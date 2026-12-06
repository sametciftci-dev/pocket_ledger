import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/demo/demo_seeder.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/core/time/local_date.dart';
import 'package:pocket_ledger/features/accounts/data/drift_account_repository.dart';
import 'package:pocket_ledger/features/budget/data/drift_budget_repository.dart';
import 'package:pocket_ledger/features/categories/data/drift_category_repository.dart';
import 'package:pocket_ledger/features/transactions/data/drift_transaction_repository.dart';
import 'package:pocket_ledger/features/transactions/domain/transaction_filter.dart';

import '../../helpers/database.dart';

void main() {
  late AppDatabase db;
  late DemoSeeder seeder;
  final clock = FakeClock(DateTime.utc(2026, 12, 6, 12));
  final today = LocalDate(2026, 12, 6);

  setUp(() {
    db = testDatabase(clock);
    final ids = SequentialIds();
    seeder = DemoSeeder(
      database: db,
      accounts: DriftAccountRepository(db),
      categories: DriftCategoryRepository(db),
      transactions: DriftTransactionRepository(db),
      budgets: DriftBudgetRepository(db, ids),
      ids: ids,
      clock: clock,
    );
  });
  tearDown(() => db.close());

  test('leaves nothing in the outbox: sample data never syncs', () async {
    await seeder.seedIfEmpty();
    expect(await db.select(db.outbox).get(), isEmpty);
    expect(await db.select(db.accounts).get(), isNotEmpty);
  });

  test('fills an empty database with six months of data', () async {
    expect(await seeder.seedIfEmpty(), isTrue);

    final accounts = await DriftAccountRepository(db).watchAccounts().first;
    expect(accounts.map((a) => a.name), [
      'Debit card',
      'Travel card',
      'Wallet',
    ]);
    expect(
      await DriftCategoryRepository(db).watchCategories().first,
      hasLength(10),
    );

    final all = await DriftTransactionRepository(db)
        .watch(const TransactionFilter())
        .first;
    expect(all.length, greaterThan(80));
    expect(all.every((t) => !t.date.isAfter(today)), isTrue);
    expect(all.last.date.yearMonth, YearMonth(2026, 7));

    final budget = DriftBudgetRepository(db, SequentialIds());
    expect(await budget.watchMonth(YearMonth(2026, 12)).first, hasLength(5));
    expect(await budget.watchMonth(YearMonth(2026, 11)).first, hasLength(5));

    // Every account ends the period with money left.
    final balances = await DriftAccountRepository(db).watchBalances().first;
    expect(balances.every((b) => b.balance.isPositive), isTrue);
  });

  test('does nothing when there is data already', () async {
    await seeder.seedIfEmpty();
    final count = (await db.select(db.transactions).get()).length;
    expect(await seeder.seedIfEmpty(), isFalse);
    expect(await db.select(db.transactions).get(), hasLength(count));
  });

  test('uses the given names', () async {
    await seeder.seedIfEmpty(
      names: const DemoNames(
        categories: {'groceries': 'Lebensmittel'},
        wallet: 'Geldbörse',
        debitCard: 'Girokarte',
        travelCard: 'Reisekarte',
      ),
    );
    final names = (await DriftCategoryRepository(
      db,
    ).watchCategories().first).map((c) => c.name);
    expect(names, contains('Lebensmittel'));
    // Missing names fall back to the key.
    expect(names, contains('eating_out'));
  });
}
