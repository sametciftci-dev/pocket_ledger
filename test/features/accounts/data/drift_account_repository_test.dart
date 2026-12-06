import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/features/accounts/data/drift_account_repository.dart';
import 'package:pocket_ledger/features/categories/data/drift_category_repository.dart';
import 'package:pocket_ledger/features/categories/domain/category.dart';
import 'package:pocket_ledger/features/transactions/data/drift_transaction_repository.dart';

import '../../../helpers/database.dart';
import '../../../helpers/fixtures.dart';

void main() {
  late FakeClock clock;
  late AppDatabase db;
  late DriftAccountRepository repo;
  late DriftTransactionRepository transactions;

  setUp(() async {
    clock = FakeClock(DateTime.utc(2026, 12, 6));
    db = testDatabase(clock);
    repo = DriftAccountRepository(db);
    transactions = DriftTransactionRepository(db);
    await DriftCategoryRepository(db).save(category('c1'));
    await DriftCategoryRepository(db)
        .save(category('c2', name: 'Salary', kind: EntryKind.income));
  });
  tearDown(() => db.close());

  Future<List<OutboxRow>> outbox(String entity) =>
      (db.select(db.outbox)..where((o) => o.entity.equals(entity))).get();

  group('save', () {
    test('creates, trims the name and queues the record for sync', () async {
      final result = await repo.save(account('a1', name: '  Wallet '));

      expect(result.valueOrNull?.name, 'Wallet');
      expect(await repo.watchAccounts().first, [account('a1', name: 'Wallet')]);
      final row = await (db.select(db.accounts)).getSingle();
      expect(row.createdAt, db.nowMs());
      expect(row.updatedAt, db.nowMs());
      expect((await outbox('accounts')).single.recordId, 'a1');
    });

    test('updates in place, keeping created_at', () async {
      await repo.save(account('a1'));
      final created = db.nowMs();
      clock.advance(const Duration(hours: 1));

      await repo.save(account('a1', name: 'Renamed', opening: 500));

      final row = await (db.select(db.accounts)).getSingle();
      expect(row.name, 'Renamed');
      expect(row.openingBalanceMinor, 500);
      expect(row.createdAt, created);
      expect(row.updatedAt, db.nowMs());
      expect(await outbox('accounts'), hasLength(1));
    });

    test('validates the name', () async {
      expect(
        await repo.save(account('a1', name: '   ')),
        const Err<Object>(ValidationFailure(ValidationIssue.nameEmpty)),
      );
      expect(
        (await repo.save(account('a1', name: 'x' * 41))).failureOrNull,
        const ValidationFailure(ValidationIssue.nameTooLong),
      );
      expect(await repo.watchAccounts().first, isEmpty);
    });

    test('allows a currency change only without transactions', () async {
      await repo.save(account('a1'));
      expect(
        (await repo.save(account('a1', currency: Currency.usd))).isOk,
        isTrue,
      );
      await transactions.save(tx('t1', currency: Currency.usd));
      expect(
        (await repo.save(account('a1', currency: Currency.gbp))).failureOrNull,
        const ValidationFailure(ValidationIssue.currencyMismatch),
      );
    });
  });

  test('lists archived accounts last, then by name ignoring case', () async {
    await repo.save(account('a1', name: 'zeta'));
    await repo.save(account('a2', name: 'Alpha', archived: true));
    await repo.save(account('a3', name: 'beta'));

    final names = (await repo.watchAccounts().first).map((a) => a.name);
    expect(names, ['beta', 'zeta', 'Alpha']);
    expect(await repo.getAccounts(), await repo.watchAccounts().first);
  });

  test('balance is opening + income - expenses, skipping deleted', () async {
    await repo.save(account('a1', opening: 10000));
    await repo.save(account('a2', currency: Currency.usd, opening: 500));
    await transactions.save(tx('t1', minor: 2500));
    await transactions.save(
      tx('t2', minor: 100000, kind: EntryKind.income, categoryId: 'c2'),
    );
    await transactions.save(tx('t3', minor: 999));
    await transactions.delete('t3');

    final balances = await repo.watchBalances().first;
    expect(balances.map((b) => b.balance), [
      const Money(107500, Currency.eur),
      const Money(500, Currency.usd),
    ]);
  });

  test('balances update when a transaction is added', () async {
    await repo.save(account('a1'));
    final stream = repo.watchBalances().map((b) => b.single.balance.minor);
    final seen = <int>[];
    final sub = stream.listen(seen.add);
    await pumpEventQueue();
    await transactions.save(tx('t1', minor: 300));
    await pumpEventQueue();
    await sub.cancel();
    expect(seen, [0, -300]);
  });

  test('balances update when an account is added or changed', () async {
    await repo.save(account('a1'));
    final seen = <List<String>>[];
    final sub = repo
        .watchBalances()
        .map((b) => [for (final x in b) '${x.account.name} ${x.balance.minor}'])
        .listen(seen.add);
    await pumpEventQueue();
    await repo.save(account('a2', name: 'Wallet', opening: 500));
    await pumpEventQueue();
    await repo.save(account('a1', name: 'Bank'));
    await pumpEventQueue();
    await sub.cancel();
    expect(seen, [
      ['Card 0'],
      ['Card 0', 'Wallet 500'],
      ['Bank 0', 'Wallet 500'],
    ]);
  });

  group('getById and delete', () {
    test('finds an account', () async {
      await repo.save(account('a1'));
      expect(await repo.getById('a1'), Ok(account('a1')));
    });

    test('deletes the account and its transactions as tombstones', () async {
      await repo.save(account('a1'));
      await repo.save(account('a2'));
      await transactions.save(tx('t1'));
      await transactions.save(tx('t2', accountId: 'a2'));
      clock.advance(const Duration(minutes: 5));

      expect(await repo.delete('a1'), const Ok<void>(null));

      expect(
        await repo.getById('a1'),
        const Err<Object>(NotFoundFailure('accounts', 'a1')),
      );
      final row = await (db.select(
        db.accounts,
      )..where((a) => a.id.equals('a1'))).getSingle();
      expect(row.deletedAt, db.nowMs());
      final t1 = await (db.select(
        db.transactions,
      )..where((t) => t.id.equals('t1'))).getSingle();
      expect(t1.deletedAt, db.nowMs());
      expect((await transactions.getById('t2')).isOk, isTrue);
      expect(
        (await outbox('transactions')).map((o) => o.recordId),
        containsAll(['t1', 't2']),
      );
    });

    test('reports an unknown id', () async {
      expect(
        await repo.delete('nope'),
        const Err<void>(NotFoundFailure('accounts', 'nope')),
      );
    });
  });
}
