import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import '../../../core/time/local_date.dart';

/// Income and expenses over a period, per currency.
final class PeriodTotals extends Equatable {
  PeriodTotals({MoneyBag? income, MoneyBag? expense})
    : income = income ?? MoneyBag.empty,
      expense = expense ?? MoneyBag.empty;

  final MoneyBag income;
  final MoneyBag expense;

  @override
  List<Object?> get props => [income, expense];
}

/// The totals of one month, for the six-month chart.
final class MonthTotals extends Equatable {
  const MonthTotals(this.month, this.totals);

  final YearMonth month;
  final PeriodTotals totals;

  @override
  List<Object?> get props => [month, totals];
}

/// The total of one category over a period. [categoryId] is `null` for
/// transactions whose category was deleted.
final class CategoryTotal extends Equatable {
  const CategoryTotal(this.categoryId, this.total);

  final String? categoryId;
  final MoneyBag total;

  @override
  List<Object?> get props => [categoryId, total];
}
