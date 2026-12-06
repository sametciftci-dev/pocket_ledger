import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/exchange_rates.dart';
import '../../../core/money/money.dart';
import '../../../core/presentation/combine.dart';
import '../../../core/presentation/converted_total.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/local_date.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_repository.dart';
import '../../rates/domain/exchange_rate_repository.dart';
import '../../transactions/domain/totals.dart';
import '../../transactions/domain/transaction_repository.dart';

/// One slice of the spending donut. [category] is `null` for
/// uncategorized spending.
final class CategorySlice extends Equatable {
  const CategorySlice(this.category, this.amount);

  final Category? category;
  final Money amount;

  @override
  List<Object?> get props => [category, amount];
}

/// Income and expenses of one month in the main currency.
final class MonthBar extends Equatable {
  const MonthBar(this.month, this.income, this.expense);

  final YearMonth month;
  final Money income;
  final Money expense;

  @override
  List<Object?> get props => [month, income, expense];
}

final class InsightsState extends Equatable {
  const InsightsState({
    required this.month,
    this.loading = true,
    this.slices = const [],
    this.totalExpense,
    this.months = const [],
    this.daily = const [],
    this.missingRates = false,
  });

  final YearMonth month;
  final bool loading;

  /// Spending per category, largest first.
  final List<CategorySlice> slices;
  final ConvertedTotal? totalExpense;

  /// The six months up to [month], oldest first.
  final List<MonthBar> months;

  /// Spending per day of [month]; index 0 is the 1st.
  final List<Money> daily;

  /// Some amounts in other currencies could not be converted.
  final bool missingRates;

  bool get isEmpty => slices.isEmpty && months.every((m) => m.expense.isZero);

  @override
  List<Object?> get props => [
    month,
    loading,
    slices,
    totalExpense,
    months,
    daily,
    missingRates,
  ];
}

/// Charts: spending by category, six months of income and expenses, and
/// spending per day. All amounts in the main currency.
class InsightsCubit extends Cubit<InsightsState> {
  InsightsCubit({
    required this._transactions,
    required this._categories,
    required this._rates,
    required Clock clock,
    required this._mainCurrency,
  }) : super(InsightsState(month: YearMonth.of(clock.now())));

  static const monthCount = 6;

  final TransactionRepository _transactions;
  final CategoryRepository _categories;
  final ExchangeRateRepository _rates;
  Currency _mainCurrency;
  StreamSubscription<List<Object?>>? _subscription;
  ExchangeRates? _loadedRates;
  List<Object?>? _last;

  Future<void> start() async {
    _loadedRates = (await _rates.latest()).valueOrNull;
    _watch(state.month);
  }

  Future<void> showMonth(YearMonth month) async {
    emit(InsightsState(month: month));
    _watch(month);
  }

  void setMainCurrency(Currency currency) {
    _mainCurrency = currency;
    if (_last != null) _onData(_last!);
  }

  // The old subscription is cancelled without waiting: a cancelled
  // subscription delivers no more events, and Drift may finish the cancel
  // only after a later event-loop turn.
  void _watch(YearMonth m) {
    unawaited(_subscription?.cancel());
    _last = null;
    _subscription = combineLatest([
      _categories.watchCategories(),
      _transactions.watchCategoryTotals(
        m.firstDay,
        m.lastDay,
        EntryKind.expense,
      ),
      _transactions.watchMonthlyTotals(m.addMonths(1 - monthCount), m),
      _transactions.watchDailyTotals(m, EntryKind.expense),
    ]).listen(_onData);
  }

  void _onData(List<Object?> data) {
    _last = data;
    final categories = {for (final c in data[0]! as List<Category>) c.id: c};
    final byCategory = data[1]! as List<CategoryTotal>;
    final monthly = data[2]! as List<MonthTotals>;
    final daily = data[3]! as Map<LocalDate, MoneyBag>;
    final to = _mainCurrency;
    final rates = _loadedRates;
    var missing = false;

    Money convert(MoneyBag bag) {
      final t = ConvertedTotal.of(bag, to, rates);
      missing |= t.missing;
      return t.amount;
    }

    final slices =
        [
            for (final t in byCategory)
              CategorySlice(categories[t.categoryId], convert(t.total)),
          ].where((s) => s.amount.isPositive).toList()
          ..sort((a, b) => b.amount.minor.compareTo(a.amount.minor));

    final m = state.month;
    emit(
      InsightsState(
        month: m,
        loading: false,
        slices: slices,
        totalExpense: ConvertedTotal.of(
          byCategory.fold(MoneyBag.empty, (sum, t) => sum + t.total),
          to,
          rates,
        ),
        months: [
          for (final mt in monthly)
            MonthBar(
              mt.month,
              convert(mt.totals.income),
              convert(mt.totals.expense),
            ),
        ],
        daily: [
          for (var d = 1; d <= m.daysInMonth; d++)
            convert(daily[LocalDate(m.year, m.month, d)] ?? MoneyBag.empty),
        ],
        missingRates: missing,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
