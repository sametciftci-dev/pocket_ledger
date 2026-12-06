import '../../../core/error/result.dart';
import 'category.dart';

abstract interface class CategoryRepository {
  /// Categories that are not deleted, optionally of one [kind], by name.
  Stream<List<Category>> watchCategories({EntryKind? kind});

  /// The categories of [watchCategories], read once.
  Future<List<Category>> getCategories({EntryKind? kind});

  Future<Result<Category>> getById(String id);

  /// Creates or updates. The kind of a category cannot change.
  Future<Result<Category>> save(Category category);

  /// Deletes the category. Its transactions keep their amounts and show as
  /// uncategorized.
  Future<Result<void>> delete(String id);
}
