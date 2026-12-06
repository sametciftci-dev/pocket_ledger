import '../../../core/error/result.dart';
import '../../../core/money/money.dart';
import '../../../core/time/local_date.dart';
import '../../categories/domain/category.dart';
import 'totals.dart';
import 'transaction.dart';
import 'transaction_filter.dart';

abstract interface class TransactionRepository {
  /// Matching transactions, newest date first.
  Stream<List<Transaction>> watch(TransactionFilter filter);

  Future<Result<Transaction>> getById(String id);

  /// Creates or updates. The account and category must exist, the category
  /// must have the same kind, and the amount must be in the account's
  /// currency.
  Future<Result<Transaction>> save(Transaction transaction);

  Future<Result<void>> delete(String id);

  /// Income and expense from [from] to [to], inclusive.
  Stream<PeriodTotals> watchTotals(LocalDate from, LocalDate to);

  /// Totals for each month from [from] to [to], inclusive, with empty
  /// months included.
  Stream<List<MonthTotals>> watchMonthlyTotals(YearMonth from, YearMonth to);

  /// Totals of [kind] per category in [from]..[to]. Unordered: amounts in
  /// different currencies can only be ranked after conversion.
  Stream<List<CategoryTotal>> watchCategoryTotals(
    LocalDate from,
    LocalDate to,
    EntryKind kind,
  );

  /// Totals of [kind] per day of [month]; days without any are left out.
  Stream<Map<LocalDate, MoneyBag>> watchDailyTotals(
    YearMonth month,
    EntryKind kind,
  );
}
