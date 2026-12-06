import 'package:equatable/equatable.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/exchange_rates.dart';
import '../../../core/money/money.dart';
import '../../../core/presentation/converted_total.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/totals.dart';
import 'budget_limit.dart';

/// How much of one category's limit is used.
final class BudgetProgress extends Equatable {
  const BudgetProgress({
    required this.category,
    required this.spent,
    this.limit,
  });

  final Category category;

  /// Spending this month, in the limit's currency (or the main currency
  /// when there is no limit).
  final ConvertedTotal spent;
  final Money? limit;

  /// Spent / limit; 0 without a limit. Above 1 means over budget.
  double get ratio =>
      limit == null || limit!.isZero ? 0 : spent.amount.minor / limit!.minor;

  /// What is left; negative when over. `null` without a limit.
  Money? get left => limit == null ? null : limit! - spent.amount;

  /// At or above 80%: close to the limit.
  bool get isWarning => limit != null && ratio >= 0.8 && ratio <= 1;
  bool get isOver => limit != null && ratio > 1;

  @override
  List<Object?> get props => [category, spent, limit];
}

/// The month's budget: every expense category with its spending and limit.
final class BudgetOverview extends Equatable {
  const BudgetOverview({
    required this.items,
    required this.totalLimit,
    required this.totalSpent,
  });

  /// Builds the overview. Categories with a limit come first, those
  /// closest to (or over) their limit at the top; then the others by
  /// spending.
  factory BudgetOverview.build({
    required List<Category> categories,
    required List<BudgetLimit> limits,
    required List<CategoryTotal> spending,
    required ExchangeRates? rates,
    required Currency mainCurrency,
  }) {
    final limitBy = {for (final l in limits) l.categoryId: l.limit};
    final spentBy = {for (final s in spending) s.categoryId: s.total};
    final items =
        [
          for (final c in categories)
            if (c.kind == EntryKind.expense &&
                (!c.archived || limitBy[c.id] != null))
              BudgetProgress(
                category: c,
                limit: limitBy[c.id],
                spent: ConvertedTotal.of(
                  spentBy[c.id] ?? MoneyBag.empty,
                  limitBy[c.id]?.currency ?? mainCurrency,
                  rates,
                ),
              ),
        ]..sort((a, b) {
          if ((a.limit == null) != (b.limit == null)) {
            return a.limit == null ? 1 : -1;
          }
          if (a.limit != null) return b.ratio.compareTo(a.ratio);
          return b.spent.amount.minor.compareTo(a.spent.amount.minor);
        });

    final limited = items.where((i) => i.limit != null);
    final limitBag = MoneyBag.of([for (final i in limited) i.limit!]);
    final spentBag = MoneyBag.of([for (final i in limited) i.spent.amount]);
    return BudgetOverview(
      items: items,
      totalLimit: ConvertedTotal.of(limitBag, mainCurrency, rates),
      totalSpent: ConvertedTotal.of(spentBag, mainCurrency, rates),
    );
  }

  final List<BudgetProgress> items;

  /// Sum of all limits and of spending in limited categories, in the main
  /// currency.
  final ConvertedTotal totalLimit;
  final ConvertedTotal totalSpent;

  bool get hasLimits => items.any((i) => i.limit != null);

  double get ratio => totalLimit.amount.isZero
      ? 0
      : totalSpent.amount.minor / totalLimit.amount.minor;

  @override
  List<Object?> get props => [items, totalLimit, totalSpent];
}
