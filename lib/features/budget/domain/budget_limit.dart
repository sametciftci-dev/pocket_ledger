import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import '../../../core/time/local_date.dart';

/// The most the user wants to spend in one expense category in one month.
final class BudgetLimit extends Equatable {
  const BudgetLimit({
    required this.id,
    required this.categoryId,
    required this.month,
    required this.limit,
  });

  final String id;
  final String categoryId;
  final YearMonth month;

  /// In the currency chosen when the limit was set, usually the main
  /// currency. Spending in other currencies is converted to it.
  final Money limit;

  @override
  List<Object?> get props => [id, categoryId, month, limit];
}
