import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_transform/stream_transform.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/presentation/combine.dart';
import '../../../core/time/local_date.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_repository.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_repository.dart';
import '../domain/transaction.dart';
import '../domain/transaction_filter.dart';
import '../domain/transaction_item.dart';
import '../domain/transaction_repository.dart';

sealed class TransactionsEvent extends Equatable {
  const TransactionsEvent();

  @override
  List<Object?> get props => [];
}

final class TransactionsStarted extends TransactionsEvent {
  const TransactionsStarted();
}

final class MonthChanged extends TransactionsEvent {
  const MonthChanged(this.month);

  final YearMonth month;

  @override
  List<Object?> get props => [month];
}

final class KindFilterChanged extends TransactionsEvent {
  const KindFilterChanged(this.kind);

  /// `null` shows both.
  final EntryKind? kind;

  @override
  List<Object?> get props => [kind];
}

final class AccountFilterChanged extends TransactionsEvent {
  const AccountFilterChanged(this.accountId);

  /// `null` shows all accounts.
  final String? accountId;

  @override
  List<Object?> get props => [accountId];
}

/// Typed into the search field. Debounced: only the last of a quick
/// series of keystrokes runs a query.
final class SearchChanged extends TransactionsEvent {
  const SearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class TransactionDeleted extends TransactionsEvent {
  const TransactionDeleted(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

final class _Reload extends TransactionsEvent {
  const _Reload();
}

/// One day in the list, with its transactions.
final class DayGroup extends Equatable {
  const DayGroup(this.day, this.items);

  final LocalDate day;
  final List<TransactionItem> items;

  @override
  List<Object?> get props => [day, items];
}

final class TransactionsState extends Equatable {
  const TransactionsState({
    required this.month,
    this.filter = const TransactionFilter(),
    this.loading = true,
    this.groups = const [],
    this.accounts = const [],
    this.failure,
  });

  final YearMonth month;

  /// Kind, account and search; the dates come from [month].
  final TransactionFilter filter;
  final bool loading;
  final List<DayGroup> groups;

  /// For the account filter.
  final List<Account> accounts;

  /// The last failed action, such as a delete, for a message.
  final Failure? failure;

  bool get isEmpty => groups.isEmpty;

  /// True when something narrows the month's list.
  bool get isFiltered =>
      filter.kind != null ||
      filter.accountId != null ||
      filter.search.trim().isNotEmpty;

  TransactionsState copyWith({
    YearMonth? month,
    TransactionFilter? filter,
    bool? loading,
    List<DayGroup>? groups,
    List<Account>? accounts,
    Failure? failure,
  }) => TransactionsState(
    month: month ?? this.month,
    filter: filter ?? this.filter,
    loading: loading ?? this.loading,
    groups: groups ?? this.groups,
    accounts: accounts ?? this.accounts,
    failure: failure,
  );

  @override
  List<Object?> get props => [
    month,
    filter,
    loading,
    groups,
    accounts,
    failure,
  ];
}

/// The transaction list with month, kind, account and search filters.
class TransactionsBloc extends Bloc<TransactionsEvent, TransactionsState> {
  TransactionsBloc({
    required this._transactions,
    required this._accounts,
    required this._categories,
    required YearMonth month,
    this.searchDebounce = const Duration(milliseconds: 300),
  }) : super(TransactionsState(month: month)) {
    on<TransactionsStarted>((_, _) => add(const _Reload()));
    on<MonthChanged>((e, emit) {
      emit(state.copyWith(month: e.month, loading: true));
      add(const _Reload());
    });
    on<KindFilterChanged>((e, emit) {
      emit(
        state.copyWith(
          filter: state.filter.copyWith(
            kind: e.kind,
            clearKind: e.kind == null,
          ),
        ),
      );
      add(const _Reload());
    });
    on<AccountFilterChanged>((e, emit) {
      emit(
        state.copyWith(
          filter: state.filter.copyWith(
            accountId: e.accountId,
            clearAccount: e.accountId == null,
          ),
        ),
      );
      add(const _Reload());
    });
    on<SearchChanged>(
      (e, emit) {
        emit(state.copyWith(filter: state.filter.copyWith(search: e.query)));
        add(const _Reload());
      },
      transformer: (events, mapper) =>
          events.debounce(searchDebounce).switchMap(mapper),
    );
    on<TransactionDeleted>(_onDeleted);
    // A new filter replaces the running query instead of queueing behind it.
    on<_Reload>(_onReload, transformer: restartable());
  }

  final TransactionRepository _transactions;
  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final Duration searchDebounce;

  Future<void> _onReload(_Reload event, Emitter<TransactionsState> emit) {
    final filter = state.filter.copyWith(
      from: state.month.firstDay,
      to: state.month.lastDay,
    );
    return emit.forEach(
      combineLatest([
        _transactions.watch(filter),
        _accounts.watchAccounts(),
        _categories.watchCategories(),
      ]),
      onData: (data) {
        final items = TransactionItem.join(
          data[0]! as List<Transaction>,
          data[1]! as List<Account>,
          data[2]! as List<Category>,
        );
        final groups = <DayGroup>[];
        for (final item in items) {
          final day = item.transaction.date;
          if (groups.isEmpty || groups.last.day != day) {
            groups.add(DayGroup(day, [item]));
          } else {
            groups.last.items.add(item);
          }
        }
        return state.copyWith(
          loading: false,
          groups: groups,
          accounts: data[1]! as List<Account>,
        );
      },
    );
  }

  Future<void> _onDeleted(
    TransactionDeleted event,
    Emitter<TransactionsState> emit,
  ) async {
    if (await _transactions.delete(event.id) case Err(:final failure)) {
      emit(state.copyWith(failure: failure));
    }
  }
}
