import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/ids/id_generator.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/time/local_date.dart';
import '../../categories/domain/category.dart';
import '../domain/budget_limit.dart';
import '../domain/budget_repository.dart';

class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository(this._db, this._ids);

  final AppDatabase _db;
  final IdGenerator _ids;

  static const entity = 'budget_limits';

  $BudgetLimitsTable get _b => _db.budgetLimits;

  /// The same id on every device for one category and month.
  String limitId(String categoryId, YearMonth month) =>
      _ids.idFor('budget:$categoryId:${month.toInt()}');

  @override
  Stream<List<BudgetLimit>> watchMonth(YearMonth month) {
    final query = _db.select(_b)
      ..where((b) => b.month.equals(month.toInt()) & b.deletedAt.isNull());
    return query.watch().map((rows) => rows.map(_toLimit).toList());
  }

  @override
  Future<Result<BudgetLimit>> setLimit(
    String categoryId,
    YearMonth month,
    Money limit,
  ) => _db.guard(() async {
    if (!limit.isPositive) {
      return const Err(ValidationFailure(ValidationIssue.amountNotPositive));
    }
    return _db.transaction(() async {
      final category =
          await (_db.select(_db.categories)
                ..where((c) => c.id.equals(categoryId) & c.deletedAt.isNull()))
              .getSingleOrNull();
      if (category == null) {
        return const Err<BudgetLimit>(
          ValidationFailure(ValidationIssue.unknownCategory),
        );
      }
      if (category.kind != EntryKind.expense) {
        return const Err<BudgetLimit>(
          ValidationFailure(ValidationIssue.categoryKindMismatch),
        );
      }
      final saved = BudgetLimit(
        id: limitId(categoryId, month),
        categoryId: categoryId,
        month: month,
        limit: limit,
      );
      await _write(saved);
      return Ok(saved);
    });
  });

  @override
  Future<Result<void>> removeLimit(String categoryId, YearMonth month) =>
      _db.guard(() async {
        final id = limitId(categoryId, month);
        return _db.transaction(() async {
          final now = _db.nowMs();
          final changed =
              await (_db.update(
                _b,
              )..where((b) => b.id.equals(id) & b.deletedAt.isNull())).write(
                BudgetLimitsCompanion(
                  deletedAt: Value(now),
                  updatedAt: Value(now),
                ),
              );
          if (changed == 0) return Err(NotFoundFailure(entity, id));
          await _db.enqueue(entity, id);
          return const Ok(null);
        });
      });

  @override
  Future<Result<int>> copyFromPreviousMonth(YearMonth month) =>
      _db.guard(() async {
        return _db.transaction(() async {
          final previous =
              await (_db.select(_b)..where(
                    (b) =>
                        b.month.equals(month.previous.toInt()) &
                        b.deletedAt.isNull(),
                  ))
                  .get();
          final current =
              await (_db.select(_b)..where(
                    (b) => b.month.equals(month.toInt()) & b.deletedAt.isNull(),
                  ))
                  .get();
          final taken = {for (final b in current) b.categoryId};
          var copied = 0;
          for (final row in previous) {
            if (taken.contains(row.categoryId)) continue;
            await _write(
              BudgetLimit(
                id: limitId(row.categoryId, month),
                categoryId: row.categoryId,
                month: month,
                limit: _toLimit(row).limit,
              ),
            );
            copied++;
          }
          return Ok(copied);
        });
      });

  Future<void> _write(BudgetLimit limit) async {
    final existing = await (_db.select(
      _b,
    )..where((b) => b.id.equals(limit.id))).getSingleOrNull();
    final now = _db.nowMs();
    await _db
        .into(_b)
        .insertOnConflictUpdate(
          BudgetLimitsCompanion.insert(
            id: limit.id,
            categoryId: limit.categoryId,
            month: limit.month.toInt(),
            limitMinor: limit.limit.minor,
            currency: limit.limit.currency.code,
            createdAt: existing?.createdAt ?? now,
            updatedAt: now,
            // Setting a limit again after removing it revives the record.
            deletedAt: const Value(null),
          ),
        );
    await _db.enqueue(entity, limit.id);
  }

  static BudgetLimit _toLimit(BudgetLimitRow r) => BudgetLimit(
    id: r.id,
    categoryId: r.categoryId,
    month: YearMonth.fromInt(r.month),
    limit: Money(r.limitMinor, Currency.fromCode(r.currency)),
  );
}
