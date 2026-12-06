import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/time/local_date.dart';
import '../../categories/domain/category.dart';
import '../domain/totals.dart';
import '../domain/transaction.dart';
import '../domain/transaction_filter.dart';
import '../domain/transaction_repository.dart';

class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._db);

  final AppDatabase _db;

  static const entity = 'transactions';

  $TransactionsTable get _t => _db.transactions;

  @override
  Stream<List<Transaction>> watch(TransactionFilter filter) {
    final query = _db.select(_t)
      ..where((t) {
        Expression<bool> where = t.deletedAt.isNull();
        if (filter.from case final from?) {
          where &= t.date.isBiggerOrEqualValue(from.toInt());
        }
        if (filter.to case final to?) {
          where &= t.date.isSmallerOrEqualValue(to.toInt());
        }
        if (filter.accountId case final id?) where &= t.accountId.equals(id);
        if (filter.categoryId case final id?) {
          where &= t.categoryId.equals(id);
        }
        if (filter.kind case final kind?) where &= t.kind.equalsValue(kind);
        return where;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.date),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);

    final search = filter.search.trim().toLowerCase();
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          if (search.isEmpty || r.note.toLowerCase().contains(search))
            _toTransaction(r),
      ],
    );
  }

  @override
  Future<Result<Transaction>> getById(String id) => _db.guard(() async {
    final row = await _find(id);
    return row == null
        ? Err(NotFoundFailure(entity, id))
        : Ok(_toTransaction(row));
  });

  @override
  Future<Result<Transaction>> save(Transaction tx) => _db.guard(() async {
    if (!tx.amount.isPositive) {
      return _invalid(ValidationIssue.amountNotPositive);
    }
    if (tx.amount.minor > Transaction.maxAmountMinor) {
      return _invalid(ValidationIssue.amountTooLarge);
    }
    final note = tx.note.trim();
    if (note.length > Transaction.maxNoteLength) {
      return _invalid(ValidationIssue.noteTooLong);
    }

    return _db.transaction(() async {
      final account =
          await (_db.select(
                _db.accounts,
              )..where((a) => a.id.equals(tx.accountId) & a.deletedAt.isNull()))
              .getSingleOrNull();
      if (account == null) return _invalid(ValidationIssue.unknownAccount);
      if (account.currency != tx.amount.currency.code) {
        return _invalid(ValidationIssue.currencyMismatch);
      }
      if (tx.categoryId case final categoryId?) {
        final category =
            await (_db.select(
                  _db.categories,
                )..where((c) => c.id.equals(categoryId) & c.deletedAt.isNull()))
                .getSingleOrNull();
        if (category == null) return _invalid(ValidationIssue.unknownCategory);
        if (category.kind != tx.kind) {
          return _invalid(ValidationIssue.categoryKindMismatch);
        }
      }

      final existing = await _find(tx.id);
      final now = _db.nowMs();
      final saved = tx.copyWith(note: note);
      await _db
          .into(_t)
          .insertOnConflictUpdate(
            TransactionsCompanion.insert(
              id: saved.id,
              accountId: saved.accountId,
              categoryId: Value(saved.categoryId),
              kind: saved.kind,
              amountMinor: saved.amount.minor,
              currency: saved.amount.currency.code,
              date: saved.date.toInt(),
              note: Value(saved.note),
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
      await (_db.update(_t)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      await _db.enqueue(entity, id);
      return const Ok(null);
    });
  });

  @override
  Stream<PeriodTotals> watchTotals(LocalDate from, LocalDate to) {
    final sum = _t.amountMinor.sum();
    final query = _db.selectOnly(_t)
      ..addColumns([_t.kind, _t.currency, sum])
      ..where(_inRange(from, to))
      ..groupBy([_t.kind, _t.currency]);
    return query.watch().map((rows) {
      final income = <Currency, int>{};
      final expense = <Currency, int>{};
      for (final r in rows) {
        final kind = _t.kind.converter.fromSql(r.read(_t.kind)!);
        (kind == EntryKind.income ? income : expense)[_currency(r)] = r.read(
          sum,
        )!;
      }
      return PeriodTotals(income: MoneyBag(income), expense: MoneyBag(expense));
    });
  }

  @override
  Stream<List<MonthTotals>> watchMonthlyTotals(YearMonth from, YearMonth to) {
    final month = _t.date / const Constant(100);
    final sum = _t.amountMinor.sum();
    final query = _db.selectOnly(_t)
      ..addColumns([month, _t.kind, _t.currency, sum])
      ..where(_inRange(from.firstDay, to.lastDay))
      ..groupBy([month, _t.kind, _t.currency]);
    return query.watch().map((rows) {
      final income = <int, Map<Currency, int>>{};
      final expense = <int, Map<Currency, int>>{};
      for (final r in rows) {
        final kind = _t.kind.converter.fromSql(r.read(_t.kind)!);
        final target = kind == EntryKind.income ? income : expense;
        target.putIfAbsent(r.read(month)!, () => {})[_currency(r)] = r.read(
          sum,
        )!;
      }
      return [
        for (var m = from; m.compareTo(to) <= 0; m = m.next)
          MonthTotals(
            m,
            PeriodTotals(
              income: MoneyBag(income[m.toInt()] ?? const {}),
              expense: MoneyBag(expense[m.toInt()] ?? const {}),
            ),
          ),
      ];
    });
  }

  @override
  Stream<List<CategoryTotal>> watchCategoryTotals(
    LocalDate from,
    LocalDate to,
    EntryKind kind,
  ) {
    final sum = _t.amountMinor.sum();
    final query = _db.selectOnly(_t)
      ..addColumns([_t.categoryId, _t.currency, sum])
      ..where(_inRange(from, to) & _t.kind.equalsValue(kind))
      ..groupBy([_t.categoryId, _t.currency]);
    return query.watch().map((rows) {
      final byCategory = <String?, Map<Currency, int>>{};
      for (final r in rows) {
        byCategory.putIfAbsent(r.read(_t.categoryId), () => {})[_currency(r)] =
            r.read(sum)!;
      }
      return [
        for (final MapEntry(:key, :value) in byCategory.entries)
          CategoryTotal(key, MoneyBag(value)),
      ];
    });
  }

  @override
  Stream<Map<LocalDate, MoneyBag>> watchDailyTotals(
    YearMonth month,
    EntryKind kind,
  ) {
    final sum = _t.amountMinor.sum();
    final query = _db.selectOnly(_t)
      ..addColumns([_t.date, _t.currency, sum])
      ..where(
        _inRange(month.firstDay, month.lastDay) & _t.kind.equalsValue(kind),
      )
      ..groupBy([_t.date, _t.currency]);
    return query.watch().map((rows) {
      final byDay = <int, Map<Currency, int>>{};
      for (final r in rows) {
        byDay.putIfAbsent(r.read(_t.date)!, () => {})[_currency(r)] = r.read(
          sum,
        )!;
      }
      return {
        for (final MapEntry(:key, :value) in byDay.entries)
          LocalDate.fromInt(key): MoneyBag(value),
      };
    });
  }

  Expression<bool> _inRange(LocalDate from, LocalDate to) =>
      _t.deletedAt.isNull() & _t.date.isBetweenValues(from.toInt(), to.toInt());

  Currency _currency(TypedResult r) => Currency.fromCode(r.read(_t.currency)!);

  Future<TransactionRow?> _find(String id) => (_db.select(
    _t,
  )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).getSingleOrNull();

  static Err<Transaction> _invalid(ValidationIssue issue) =>
      Err(ValidationFailure(issue));

  static Transaction _toTransaction(TransactionRow r) => Transaction(
    id: r.id,
    accountId: r.accountId,
    categoryId: r.categoryId,
    kind: r.kind,
    amount: Money(r.amountMinor, Currency.fromCode(r.currency)),
    date: LocalDate.fromInt(r.date),
    note: r.note,
  );
}
