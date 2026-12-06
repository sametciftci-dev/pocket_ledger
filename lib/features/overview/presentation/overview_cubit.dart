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
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_repository.dart';
import '../../budget/domain/budget_limit.dart';
import '../../budget/domain/budget_progress.dart';
import '../../budget/domain/budget_repository.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_repository.dart';
import '../../rates/domain/exchange_rate_repository.dart';
import '../../transactions/domain/totals.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_filter.dart';
import '../../transactions/domain/transaction_item.dart';
import '../../transactions/domain/transaction_repository.dart';

final class OverviewState extends Equatable {
  const OverviewState({
    required this.month,
    this.loading = true,
    this.income,
    this.expense,
    this.balance,
    this.accountCount = 0,
    this.budget,
    this.recent = const [],
    this.rates,
  });

  final YearMonth month;
  final bool loading;
  final ConvertedTotal? income;
  final ConvertedTotal? expense;

  /// All account balances, in the main currency.
  final ConvertedTotal? balance;
  final int accountCount;
  final BudgetOverview? budget;

  /// The five newest transactions.
  final List<TransactionItem> recent;

  /// `null` when no rates could be loaded yet.
  final ExchangeRates? rates;

  Money? get net => income == null || expense == null
      ? null
      : income!.amount - expense!.amount;

  /// Some total was converted or is missing other currencies.
  bool get usesRates => [
    income,
    expense,
    balance,
  ].any((t) => t != null && (t.converted || t.missing));

  @override
  List<Object?> get props => [
    month,
    loading,
    income,
    expense,
    balance,
    accountCount,
    budget,
    recent,
    rates,
  ];
}

/// The month at a glance: income, spending, balances, budget, recent
/// transactions. Everything updates live from the database.
class OverviewCubit extends Cubit<OverviewState> {
  OverviewCubit({
    required this._transactions,
    required this._accounts,
    required this._categories,
    required this._budgets,
    required this._rates,
    required Clock clock,
    required this._mainCurrency,
  }) : super(OverviewState(month: YearMonth.of(clock.now())));

  final TransactionRepository _transactions;
  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final BudgetRepository _budgets;
  final ExchangeRateRepository _rates;
  Currency _mainCurrency;
  StreamSubscription<List<Object?>>? _subscription;
  ExchangeRates? _loadedRates;

  Future<void> start() async {
    _loadedRates = (await _rates.latest()).valueOrNull;
    final m = state.month;
    _subscription = combineLatest([
      _transactions.watchTotals(m.firstDay, m.lastDay),
      _accounts.watchBalances(),
      _categories.watchCategories(),
      _budgets.watchMonth(m),
      _transactions.watchCategoryTotals(
        m.firstDay,
        m.lastDay,
        EntryKind.expense,
      ),
      _transactions.watch(const TransactionFilter()),
      _accounts.watchAccounts(),
    ]).listen(_onData);
  }

  /// Recomputes the totals in a new main currency.
  void setMainCurrency(Currency currency) {
    _mainCurrency = currency;
    if (_last != null) _onData(_last!);
  }

  List<Object?>? _last;

  void _onData(List<Object?> data) {
    _last = data;
    final totals = data[0]! as PeriodTotals;
    final balances = data[1]! as List<AccountBalance>;
    final categories = data[2]! as List<Category>;
    final limits = data[3]! as List<BudgetLimit>;
    final spending = data[4]! as List<CategoryTotal>;
    final all = data[5]! as List<Transaction>;
    final accounts = data[6]! as List<Account>;
    final rates = _loadedRates;
    final to = _mainCurrency;

    emit(
      OverviewState(
        month: state.month,
        loading: false,
        income: ConvertedTotal.of(totals.income, to, rates),
        expense: ConvertedTotal.of(totals.expense, to, rates),
        balance: ConvertedTotal.of(
          MoneyBag.of(balances.map((b) => b.balance)),
          to,
          rates,
        ),
        accountCount: balances.length,
        budget: BudgetOverview.build(
          categories: categories,
          limits: limits,
          spending: spending,
          rates: rates,
          mainCurrency: to,
        ),
        recent: TransactionItem.join(
          all.take(5).toList(),
          accounts,
          categories,
        ),
        rates: rates,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
