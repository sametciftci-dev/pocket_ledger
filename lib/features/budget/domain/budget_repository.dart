import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/time/local_date.dart';
import 'budget_limit.dart';

abstract interface class BudgetRepository {
  /// The limits of [month].
  Stream<List<BudgetLimit>> watchMonth(YearMonth month);

  /// Sets the limit of [categoryId] in [month], replacing any earlier one.
  /// The category must be an expense category and [limit] positive.
  Future<Result<BudgetLimit>> setLimit(
    String categoryId,
    YearMonth month,
    Money limit,
  );

  Future<Result<void>> removeLimit(String categoryId, YearMonth month);

  /// Copies the limits of the month before [month] into [month], for
  /// categories that have none there yet. Returns how many were copied.
  Future<Result<int>> copyFromPreviousMonth(YearMonth month);
}
