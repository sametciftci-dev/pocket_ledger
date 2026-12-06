import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failure.dart';
import '../../../core/ids/id_generator.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/exchange_rates.dart';
import '../../../core/money/money.dart';
import '../../../core/presentation/converted_total.dart';
import '../../rates/domain/exchange_rate_repository.dart';
import '../domain/account.dart';
import '../domain/account_repository.dart';

final class AccountsState extends Equatable {
  const AccountsState({
    this.loading = true,
    this.balances = const [],
    this.total,
    this.rates,
  });

  final bool loading;

  /// Active accounts first, archived last.
  final List<AccountBalance> balances;

  /// All balances in the main currency.
  final ConvertedTotal? total;
  final ExchangeRates? rates;

  @override
  List<Object?> get props => [loading, balances, total, rates];
}

/// The account list with balances, and the actions of the account form.
class AccountsCubit extends Cubit<AccountsState> {
  AccountsCubit({
    required this._accounts,
    required this._rates,
    required this._ids,
    required this._mainCurrency,
  }) : super(const AccountsState());

  final AccountRepository _accounts;
  final ExchangeRateRepository _rates;
  final IdGenerator _ids;
  Currency _mainCurrency;
  StreamSubscription<List<AccountBalance>>? _subscription;
  ExchangeRates? _loadedRates;
  List<AccountBalance>? _last;

  Future<void> start() async {
    _loadedRates = (await _rates.latest()).valueOrNull;
    _subscription = _accounts.watchBalances().listen(_onData);
  }

  void setMainCurrency(Currency currency) {
    _mainCurrency = currency;
    if (_last != null) _onData(_last!);
  }

  void _onData(List<AccountBalance> balances) {
    _last = balances;
    final active = balances.where((b) => !b.account.archived);
    emit(
      AccountsState(
        loading: false,
        balances: balances,
        total: ConvertedTotal.of(
          MoneyBag.of(active.map((b) => b.balance)),
          _mainCurrency,
          _loadedRates,
        ),
        rates: _loadedRates,
      ),
    );
  }

  /// Creates an account (when [id] is `null`) or updates one. Returns the
  /// failure to show in the form, or `null` on success.
  Future<Failure?> save({
    String? id,
    required String name,
    required AccountType type,
    required Currency currency,
    required int openingBalanceMinor,
    bool archived = false,
  }) async {
    final result = await _accounts.save(
      Account(
        id: id ?? _ids.newId(),
        name: name,
        type: type,
        currency: currency,
        openingBalanceMinor: openingBalanceMinor,
        archived: archived,
      ),
    );
    return result.failureOrNull;
  }

  Future<Failure?> setArchived(Account account, {required bool archived}) =>
      _accounts
          .save(account.copyWith(archived: archived))
          .then((r) => r.failureOrNull);

  Future<Failure?> delete(String id) =>
      _accounts.delete(id).then((r) => r.failureOrNull);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
