import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';

class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);

  final AppDatabase _db;

  static const entity = 'categories';

  @override
  Stream<List<Category>> watchCategories({EntryKind? kind}) =>
      _listQuery(kind).watch().map((rows) => rows.map(toCategory).toList());

  @override
  Future<List<Category>> getCategories({EntryKind? kind}) async =>
      (await _listQuery(kind).get()).map(toCategory).toList();

  SimpleSelectStatement<$CategoriesTable, CategoryRow> _listQuery(
    EntryKind? kind,
  ) => _db.select(_db.categories)
    ..where(
      (c) =>
          c.deletedAt.isNull() &
          (kind == null ? const Constant(true) : c.kind.equalsValue(kind)),
    )
    ..orderBy([(c) => OrderingTerm.asc(c.name.collate(Collate.noCase))]);

  @override
  Future<Result<Category>> getById(String id) => _db.guard(() async {
    final row = await _find(id);
    return row == null ? Err(NotFoundFailure(entity, id)) : Ok(toCategory(row));
  });

  @override
  Future<Result<Category>> save(Category category) => _db.guard(() async {
    final name = category.name.trim();
    if (name.isEmpty) {
      return const Err(ValidationFailure(ValidationIssue.nameEmpty));
    }
    if (name.length > Category.maxNameLength) {
      return const Err(ValidationFailure(ValidationIssue.nameTooLong));
    }
    final saved = category.copyWith(name: name);

    return _db.transaction(() async {
      final existing = await _find(category.id);
      if (existing != null && existing.kind != category.kind) {
        return const Err<Category>(
          ValidationFailure(ValidationIssue.categoryKindMismatch),
        );
      }
      final now = _db.nowMs();
      await _db
          .into(_db.categories)
          .insertOnConflictUpdate(
            CategoriesCompanion.insert(
              id: saved.id,
              name: saved.name,
              kind: saved.kind,
              icon: saved.icon,
              colorIndex: saved.colorIndex,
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
      await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      await _db.enqueue(entity, id);

      // Transactions keep the id and show as uncategorized; budget limits
      // for the category have nothing left to measure and go.
      final b = _db.budgetLimits;
      final limits =
          await (_db.selectOnly(b)
                ..addColumns([b.id])
                ..where(b.categoryId.equals(id) & b.deletedAt.isNull()))
              .map((r) => r.read(b.id)!)
              .get();
      await (_db.update(b)..where((r) => r.id.isIn(limits))).write(
        BudgetLimitsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      for (final limitId in limits) {
        await _db.enqueue('budget_limits', limitId);
      }
      return const Ok(null);
    });
  });

  Future<CategoryRow?> _find(String id) => (_db.select(
    _db.categories,
  )..where((c) => c.id.equals(id) & c.deletedAt.isNull())).getSingleOrNull();

  static Category toCategory(CategoryRow r) => Category(
    id: r.id,
    name: r.name,
    kind: r.kind,
    icon: r.icon,
    colorIndex: r.colorIndex,
    archived: r.archived,
  );
}
