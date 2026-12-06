import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/core/time/local_date.dart';
import 'package:pocket_ledger/features/accounts/data/drift_account_repository.dart';
import 'package:pocket_ledger/features/categories/data/drift_category_repository.dart';
import 'package:pocket_ledger/features/categories/domain/category.dart';
import 'package:pocket_ledger/features/transactions/data/drift_transaction_repository.dart';
import 'package:pocket_ledger/features/transactions/domain/totals.dart';
import 'package:pocket_ledger/features/transactions/domain/transaction.dart';
import 'package:pocket_ledger/features/transactions/domain/transaction_filter.dart';

import '../../../helpers/database.dart';
import '../../../helpers/fixtures.dart';

void main() {
  late FakeClock clock;
  late AppDatabase db;
  late DriftTransactionRepository repo;

  LocalDate d(int month, int day) => LocalDate(2026, month, day);

  setUp(() async {
    clock = FakeClock(DateTime.utc(2026, 12, 6));
    db = testDatabase(clock);
    repo = DriftTransactionRepository(db);
    final accounts = DriftAccountRepository(db);
    await accounts.save(account('a1'));
    await accounts.save(account('a2', name: 'Travel', currency: Currency.usd));
    final categories = DriftCategoryRepository(db);
    await categories.save(category('c1'));
    await categories.save(category('c2', name: 'Fun'));
    await categories.save(
      category('c3', name: 'Salary', kind: EntryKind.income),
    );
  });
  tearDown(() => db.close());

  group('save', () {
    test('stores a transaction and queues it', () async {
      final t = tx('t1', note: '  coffee  ');
      expect(await repo.save(t), Ok(t.copyWith(note: 'coffee')));
      expect(await repo.getById('t1'), Ok(t.copyWith(note: 'coffee')));
      final queued = await db.select(db.outbox).get();
      expect(queued.where((o) => o.entity == 'transactions'), hasLength(1));
    });

    test('keeps created_at on update', () async {
      await repo.save(tx('t1'));
      final created = db.nowMs();
      clock.advance(const Duration(days: 1));
      await repo.save(tx('t1', minor: 2000));
      final row = await db.select(db.transactions).getSingle();
      expect(row.createdAt, created);
      expect(row.updatedAt, db.nowMs());
      expect(row.amountMinor, 2000);
    });

    final invalid = <String, (Transaction, ValidationIssue)>{
      'zero amount': (tx('t', minor: 0), ValidationIssue.amountNotPositive),
      'negative amount': (
        tx('t', minor: -5),
        ValidationIssue.amountNotPositive,
      ),
      'huge amount': (
        tx('t', minor: Transaction.maxAmountMinor + 1),
        ValidationIssue.amountTooLarge,
      ),
      'long note': (tx('t', note: 'x' * 201), ValidationIssue.noteTooLong),
      'unknown account': (
        tx('t', accountId: 'nope'),
        ValidationIssue.unknownAccount,
      ),
      'wrong currency': (
        tx('t', currency: Currency.usd),
        ValidationIssue.currencyMismatch,
      ),
      'unknown category': (
        tx('t', categoryId: 'nope'),
        ValidationIssue.unknownCategory,
      ),
      'income in an expense category': (
        tx('t', kind: EntryKind.income),
        ValidationIssue.categoryKindMismatch,
      ),
    };
    for (final MapEntry(key: name, value: (t, issue)) in invalid.entries) {
      test('rejects $name', () async {
        expect((await repo.save(t)).failureOrNull, ValidationFailure(issue));
        expect(await db.select(db.transactions).get(), isEmpty);
      });
    }

    test('allows no category', () async {
      expect((await repo.save(tx('t1', categoryId: null))).isOk, isTrue);
    });
  });

  test('delete leaves a tombstone and hides the transaction', () async {
    await repo.save(tx('t1'));
    expect(await repo.delete('t1'), const Ok<void>(null));
    expect(
      await repo.getById('t1'),
      const Err<Object>(NotFoundFailure('transactions', 't1')),
    );
    expect(await repo.watch(const TransactionFilter()).first, isEmpty);
    expect((await db.select(db.transactions).getSingle()).deletedAt, isNotNull);
    expect(
      await repo.delete('t1'),
      const Err<void>(NotFoundFailure('transactions', 't1')),
    );
  });

  group('watch', () {
    setUp(() async {
      await repo.save(tx('t1', date: d(11, 30), note: 'Bäckerei'));
      await repo.save(tx('t2', date: d(12, 1), categoryId: 'c2'));
      clock.advance(const Duration(seconds: 1));
      await repo.save(tx('t3', date: d(12, 1), note: 'İstanbul trip'));
      await repo.save(
        tx(
          't4',
          date: d(12, 5),
          accountId: 'a2',
          currency: Currency.usd,
          categoryId: null,
        ),
      );
      await repo.save(
        tx('t5', date: d(12, 2), kind: EntryKind.income, categoryId: 'c3'),
      );
    });

    Future<List<String>> ids(TransactionFilter f) async =>
        (await repo.watch(f).first).map((t) => t.id).toList();

    test('newest date first, then newest created', () async {
      expect(await ids(const TransactionFilter()), [
        't4',
        't5',
        't3',
        't2',
        't1',
      ]);
    });

    test('filters by month, account, category and kind', () async {
      final december = TransactionFilter.month(YearMonth(2026, 12));
      expect(await ids(december), ['t4', 't5', 't3', 't2']);
      expect(await ids(december.copyWith(accountId: 'a2')), ['t4']);
      expect(await ids(december.copyWith(categoryId: 'c2')), ['t2']);
      expect(await ids(december.copyWith(kind: EntryKind.income)), ['t5']);
      expect(
        await ids(
          december
              .copyWith(kind: EntryKind.income)
              .copyWith(clearKind: true, accountId: 'a1')
              .copyWith(clearAccount: true, categoryId: 'c1')
              .copyWith(clearCategory: true),
        ),
        ['t4', 't5', 't3', 't2'],
      );
    });

    test('searches notes case-insensitively beyond ASCII', () async {
      expect(await ids(const TransactionFilter(search: 'BÄCK')), ['t1']);
      expect(await ids(const TransactionFilter(search: ' trip ')), ['t3']);
    });
  });

  group('totals', () {
    setUp(() async {
      await repo.save(tx('t1', date: d(10, 3), minor: 500));
      await repo.save(tx('t2', date: d(12, 1), minor: 1000));
      await repo.save(tx('t3', date: d(12, 1), minor: 250, categoryId: 'c2'));
      await repo.save(tx('t4', date: d(12, 4), minor: 750));
      await repo.save(
        tx(
          't5',
          date: d(12, 4),
          minor: 4000,
          accountId: 'a2',
          currency: Currency.usd,
        ),
      );
      await repo.save(
        tx(
          't6',
          date: d(12, 2),
          minor: 300000,
          kind: EntryKind.income,
          categoryId: 'c3',
        ),
      );
      await repo.save(tx('gone', date: d(12, 3), minor: 99999));
      await repo.delete('gone');
    });

    test('per period, by kind and currency', () async {
      final totals = await repo.watchTotals(d(12, 1), d(12, 31)).first;
      expect(
        totals,
        PeriodTotals(
          income: MoneyBag({Currency.eur: 300000}),
          expense: MoneyBag({Currency.eur: 2000, Currency.usd: 4000}),
        ),
      );
    });

    test('per month, with empty months', () async {
      final months = await repo
          .watchMonthlyTotals(YearMonth(2026, 10), YearMonth(2026, 12))
          .first;
      expect(months.map((m) => m.month), [
        YearMonth(2026, 10),
        YearMonth(2026, 11),
        YearMonth(2026, 12),
      ]);
      expect(months[0].totals.expense, MoneyBag({Currency.eur: 500}));
      expect(months[1].totals, PeriodTotals());
      expect(months[2].totals.income, MoneyBag({Currency.eur: 300000}));
    });

    test('per category', () async {
      final byCategory = await repo
          .watchCategoryTotals(d(12, 1), d(12, 31), EntryKind.expense)
          .first;
      expect(byCategory.toSet(), {
        CategoryTotal('c1', MoneyBag({Currency.eur: 1750, Currency.usd: 4000})),
        CategoryTotal('c2', MoneyBag({Currency.eur: 250})),
      });
    });

    test('per day', () async {
      final daily = await repo
          .watchDailyTotals(YearMonth(2026, 12), EntryKind.expense)
          .first;
      expect(daily, {
        d(12, 1): MoneyBag({Currency.eur: 1250}),
        d(12, 4): MoneyBag({Currency.eur: 750, Currency.usd: 4000}),
      });
    });
  });
}
