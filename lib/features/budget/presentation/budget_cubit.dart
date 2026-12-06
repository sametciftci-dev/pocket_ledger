import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/ids/id_generator.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/exchange_rates.dart';
import '../../../core/money/money.dart';
import '../../../core/presentation/combine.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/local_date.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_repository.dart';
import '../../rates/domain/exchange_rate_repository.dart';
import '../../transactions/domain/totals.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/budget_limit.dart';
import '../domain/budget_progress.dart';
import '../domain/budget_repository.dart';

final class BudgetState extends Equatable {
  const BudgetState({
    required this.month,
    this.loading = true,
    this.overview,
    this.categories = const [],
    this.mainCurrency = Currency.eur,
  });

  final YearMonth month;
  final bool loading;
  final BudgetOverview? overview;

  /// All categories, for the category manager.
  final List<Category> categories;
  final Currency mainCurrency;

  @override
  List<Object?> get props => [
    month,
    loading,
    overview,
    categories,
    mainCurrency,
  ];
}

/// Monthly limits per expense category, and the category manager.
class BudgetCubit extends Cubit<BudgetState> {
  BudgetCubit({
    required this._budgets,
    required this._categories,
    required this._transactions,
    required this._rates,
    required this._ids,
    required Clock clock,
    required Currency mainCurrency,
  }) : super(
         BudgetState(
           month: YearMonth.of(clock.now()),
           mainCurrency: mainCurrency,
         ),
       );

  final BudgetRepository _budgets;
  final CategoryRepository _categories;
  final TransactionRepository _transactions;
  final ExchangeRateRepository _rates;
  final IdGenerator _ids;
  StreamSubscription<List<Object?>>? _subscription;
  ExchangeRates? _loadedRates;
  List<Object?>? _last;

  Future<void> start() async {
    _loadedRates = (await _rates.latest()).valueOrNull;
    _watch(state.month);
  }

  Future<void> showMonth(YearMonth month) async {
    emit(
      BudgetState(
        month: month,
        categories: state.categories,
        mainCurrency: state.mainCurrency,
      ),
    );
    _watch(month);
  }

  void setMainCurrency(Currency currency) {
    emit(
      BudgetState(
        month: state.month,
        loading: state.loading,
        overview: state.overview,
        categories: state.categories,
        mainCurrency: currency,
      ),
    );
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
      _budgets.watchMonth(m),
      _transactions.watchCategoryTotals(
        m.firstDay,
        m.lastDay,
        EntryKind.expense,
      ),
    ]).listen(_onData);
  }

  void _onData(List<Object?> data) {
    _last = data;
    final categories = data[0]! as List<Category>;
    emit(
      BudgetState(
        month: state.month,
        loading: false,
        categories: categories,
        mainCurrency: state.mainCurrency,
        overview: BudgetOverview.build(
          categories: categories,
          limits: data[1]! as List<BudgetLimit>,
          spending: data[2]! as List<CategoryTotal>,
          rates: _loadedRates,
          mainCurrency: state.mainCurrency,
        ),
      ),
    );
  }

  Future<Failure?> setLimit(String categoryId, Money limit) => _budgets
      .setLimit(categoryId, state.month, limit)
      .then((r) => r.failureOrNull);

  Future<Failure?> removeLimit(String categoryId) => _budgets
      .removeLimit(categoryId, state.month)
      .then((r) => r.failureOrNull);

  /// Copies last month's limits; the result is how many were copied.
  Future<Result<int>> copyFromPreviousMonth() =>
      _budgets.copyFromPreviousMonth(state.month);

  Future<Failure?> saveCategory({
    String? id,
    required String name,
    required EntryKind kind,
    required String icon,
    required int colorIndex,
  }) => _categories
      .save(
        Category(
          id: id ?? _ids.newId(),
          name: name,
          kind: kind,
          icon: icon,
          colorIndex: colorIndex,
        ),
      )
      .then((r) => r.failureOrNull);

  Future<Failure?> deleteCategory(String id) =>
      _categories.delete(id).then((r) => r.failureOrNull);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
