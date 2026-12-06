import 'package:drift/drift.dart';
import 'package:stream_transform/stream_transform.dart';

import '../../../core/database/app_database.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../categories/domain/category.dart';
import '../domain/account.dart';
import '../domain/account_repository.dart';

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._db);

  final AppDatabase _db;

  static const entity = 'accounts';

  SimpleSelectStatement<$AccountsTable, AccountRow> get _listQuery =>
      _db.select(_db.accounts)
        ..where((a) => a.deletedAt.isNull())
        ..orderBy([
          (a) => OrderingTerm.asc(a.archived),
          (a) => OrderingTerm.asc(a.name.collate(Collate.noCase)),
        ]);

  @override
  Stream<List<Account>> watchAccounts() =>
      _listQuery.watch().map((rows) => rows.map(_toAccount).toList());

  @override
  Future<List<Account>> getAccounts() async =>
      (await _listQuery.get()).map(_toAccount).toList();

  @override
  Stream<List<AccountBalance>> watchBalances() {
    final t = _db.transactions;
    final signed = CaseWhenExpression<int>(
      cases: [
        CaseWhen(t.kind.equalsValue(EntryKind.expense), then: -t.amountMinor),
      ],
      orElse: t.amountMinor,
    );
    final sum = signed.sum();
    final query = _db.selectOnly(t)
      ..addColumns([t.accountId, sum])
      ..where(t.deletedAt.isNull())
      ..groupBy([t.accountId]);
    final sums = query.watch().map(
      (rows) => {for (final r in rows) r.read(t.accountId)!: r.read(sum) ?? 0},
    );

    // Both queries stay open; a change to either rebuilds the list.
    return watchAccounts().combineLatest(
      sums,
      (accounts, byAccount) => [
        for (final a in accounts)
          AccountBalance(
            a,
            a.openingBalance + Money(byAccount[a.id] ?? 0, a.currency),
          ),
      ],
    );
  }

  @override
  Future<Result<Account>> getById(String id) => _db.guard(() async {
    final row = await _find(id);
    return row == null ? Err(NotFoundFailure(entity, id)) : Ok(_toAccount(row));
  });

  @override
  Future<Result<Account>> save(Account account) => _db.guard(() async {
    final name = account.name.trim();
    if (name.isEmpty) {
      return const Err(ValidationFailure(ValidationIssue.nameEmpty));
    }
    if (name.length > Account.maxNameLength) {
      return const Err(ValidationFailure(ValidationIssue.nameTooLong));
    }
    final saved = account.copyWith(name: name);

    return _db.transaction(() async {
      final existing = await _find(account.id);
      if (existing != null &&
          existing.currency != account.currency.code &&
          await _hasTransactions(account.id)) {
        return const Err<Account>(
          ValidationFailure(ValidationIssue.currencyMismatch),
        );
      }
      final now = _db.nowMs();
      await _db
          .into(_db.accounts)
          .insertOnConflictUpdate(
            AccountsCompanion.insert(
              id: saved.id,
              name: saved.name,
              type: saved.type,
              currency: saved.currency.code,
              openingBalanceMinor: saved.openingBalanceMinor,
              archived: Value(saved.archived),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      await _db.enqueue(entity, saved.id);
      return Ok(saved);
    });
  });

  @override
  Future<Result<void>> delete(String id) => _db.guard(() async {
    return _db.transaction(() async {
      if (await _find(id) == null) return Err(NotFoundFailure(entity, id));
      final now = _db.nowMs();
      await (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      await _db.enqueue(entity, id);

      // Its transactions go too, each as its own tombstone to sync.
      final t = _db.transactions;
      final ids =
          await (_db.selectOnly(t)
                ..addColumns([t.id])
                ..where(t.accountId.equals(id) & t.deletedAt.isNull()))
              .map((r) => r.read(t.id)!)
              .get();
      await (_db.update(t)..where((r) => r.id.isIn(ids))).write(
        TransactionsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      for (final txId in ids) {
        await _db.enqueue('transactions', txId);
      }
      return const Ok(null);
    });
  });

  Future<AccountRow?> _find(String id) => (_db.select(
    _db.accounts,
  )..where((a) => a.id.equals(id) & a.deletedAt.isNull())).getSingleOrNull();

  Future<bool> _hasTransactions(String accountId) async {
    final t = _db.transactions;
    final count = t.id.count();
    final row =
        await (_db.selectOnly(t)
              ..addColumns([count])
              ..where(t.accountId.equals(accountId) & t.deletedAt.isNull()))
            .getSingle();
    return row.read(count)! > 0;
  }

  static Account _toAccount(AccountRow r) => Account(
    id: r.id,
    name: r.name,
    type: r.type,
    currency: Currency.fromCode(r.currency),
    openingBalanceMinor: r.openingBalanceMinor,
    archived: r.archived,
  );
}
