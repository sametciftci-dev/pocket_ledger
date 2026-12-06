import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/format/money_format.dart';
import '../../../core/ids/id_generator.dart';
import '../../../core/money/money.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/local_date.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_repository.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_repository.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

sealed class TransactionFormEvent extends Equatable {
  const TransactionFormEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the form for a new transaction, or for [id] to edit one.
final class FormStarted extends TransactionFormEvent {
  const FormStarted({this.id});

  final String? id;

  @override
  List<Object?> get props => [id];
}

final class KindChanged extends TransactionFormEvent {
  const KindChanged(this.kind);

  final EntryKind kind;

  @override
  List<Object?> get props => [kind];
}

final class AmountChanged extends TransactionFormEvent {
  const AmountChanged(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

final class AccountChanged extends TransactionFormEvent {
  const AccountChanged(this.accountId);

  final String accountId;

  @override
  List<Object?> get props => [accountId];
}

final class CategoryChanged extends TransactionFormEvent {
  const CategoryChanged(this.categoryId);

  final String categoryId;

  @override
  List<Object?> get props => [categoryId];
}

final class DateChanged extends TransactionFormEvent {
  const DateChanged(this.date);

  final LocalDate date;

  @override
  List<Object?> get props => [date];
}

final class NoteChanged extends TransactionFormEvent {
  const NoteChanged(this.note);

  final String note;

  @override
  List<Object?> get props => [note];
}

final class FormSubmitted extends TransactionFormEvent {
  const FormSubmitted();
}

final class FormDeleteRequested extends TransactionFormEvent {
  const FormDeleteRequested();
}

enum FormStatus { loading, editing, saving, saved, deleted, notFound }

final class TransactionFormState extends Equatable {
  const TransactionFormState({
    this.status = FormStatus.loading,
    this.id,
    this.isNew = true,
    this.kind = EntryKind.expense,
    this.amountText = '',
    this.accountId,
    this.categoryId,
    required this.date,
    this.note = '',
    this.accounts = const [],
    this.categories = const [],
    this.failure,
    this.showErrors = false,
  });

  final FormStatus status;
  final String? id;
  final bool isNew;
  final EntryKind kind;

  /// What the user typed; parsed on submit with the account's currency.
  final String amountText;
  final String? accountId;
  final String? categoryId;
  final LocalDate date;
  final String note;

  /// Accounts that can be chosen (not archived, plus the current one).
  final List<Account> accounts;

  /// All categories; [categoriesForKind] filters them.
  final List<Category> categories;

  /// Why the last save or delete failed.
  final Failure? failure;

  /// Field errors appear only after the first submit.
  final bool showErrors;

  Account? get account => accounts.where((a) => a.id == accountId).firstOrNull;

  List<Category> get categoriesForKind => [
    for (final c in categories)
      if (c.kind == kind && (!c.archived || c.id == categoryId)) c,
  ];

  /// The amount in minor units, or `null` if it does not parse.
  int? get amountMinor {
    final a = account;
    return a == null ? null : parseAmount(amountText, a.currency);
  }

  /// The field-level problem with the amount, if any.
  ValidationIssue? get amountIssue {
    final minor = amountMinor;
    if (minor == null || minor <= 0) return ValidationIssue.amountNotPositive;
    if (minor > Transaction.maxAmountMinor) {
      return ValidationIssue.amountTooLarge;
    }
    return null;
  }

  bool get canSubmit => status == FormStatus.editing;

  TransactionFormState copyWith({
    FormStatus? status,
    String? id,
    bool? isNew,
    EntryKind? kind,
    String? amountText,
    String? accountId,
    String? categoryId,
    bool clearCategory = false,
    LocalDate? date,
    String? note,
    List<Account>? accounts,
    List<Category>? categories,
    Failure? failure,
    bool? showErrors,
  }) => TransactionFormState(
    status: status ?? this.status,
    id: id ?? this.id,
    isNew: isNew ?? this.isNew,
    kind: kind ?? this.kind,
    amountText: amountText ?? this.amountText,
    accountId: accountId ?? this.accountId,
    categoryId: clearCategory ? null : categoryId ?? this.categoryId,
    date: date ?? this.date,
    note: note ?? this.note,
    accounts: accounts ?? this.accounts,
    categories: categories ?? this.categories,
    failure: failure,
    showErrors: showErrors ?? this.showErrors,
  );

  @override
  List<Object?> get props => [
    status,
    id,
    isNew,
    kind,
    amountText,
    accountId,
    categoryId,
    date,
    note,
    accounts,
    categories,
    failure,
    showErrors,
  ];
}

/// Creates or edits one transaction. The page fills its text fields from
/// the state once, after loading, and sends an event on every change.
class TransactionFormBloc
    extends Bloc<TransactionFormEvent, TransactionFormState> {
  TransactionFormBloc({
    required this._transactions,
    required this._accounts,
    required this._categories,
    required this._ids,
    required Clock clock,
    required this.locale,
  }) : super(TransactionFormState(date: LocalDate.fromDateTime(clock.now()))) {
    on<FormStarted>(_onStarted);
    on<KindChanged>((e, emit) {
      final keep = state.categories.any(
        (c) => c.id == state.categoryId && c.kind == e.kind,
      );
      emit(state.copyWith(kind: e.kind, clearCategory: !keep));
    });
    on<AmountChanged>((e, emit) => emit(state.copyWith(amountText: e.text)));
    on<AccountChanged>(
      (e, emit) => emit(state.copyWith(accountId: e.accountId)),
    );
    on<CategoryChanged>(
      (e, emit) => emit(state.copyWith(categoryId: e.categoryId)),
    );
    on<DateChanged>((e, emit) => emit(state.copyWith(date: e.date)));
    on<NoteChanged>((e, emit) => emit(state.copyWith(note: e.note)));
    // A second tap on Save while saving is ignored.
    on<FormSubmitted>(_onSubmitted, transformer: droppable());
    on<FormDeleteRequested>(_onDelete, transformer: droppable());
  }

  final TransactionRepository _transactions;
  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final IdGenerator _ids;

  /// For filling the amount field when editing (`12.50` or `12,50`).
  final String locale;

  Future<void> _onStarted(
    FormStarted event,
    Emitter<TransactionFormState> emit,
  ) async {
    final accounts = await _accounts.getAccounts();
    final categories = await _categories.getCategories();
    final id = event.id;

    if (id == null) {
      final usable = accounts.where((a) => !a.archived).toList();
      emit(
        state.copyWith(
          status: FormStatus.editing,
          id: _ids.newId(),
          isNew: true,
          accounts: usable,
          categories: categories,
          accountId: usable.firstOrNull?.id,
        ),
      );
      return;
    }

    switch (await _transactions.getById(id)) {
      case Err():
        emit(state.copyWith(status: FormStatus.notFound));
      case Ok(value: final t):
        emit(
          state.copyWith(
            status: FormStatus.editing,
            id: t.id,
            isNew: false,
            kind: t.kind,
            amountText: editableAmount(t.amount, locale),
            accountId: t.accountId,
            categoryId: t.categoryId,
            date: t.date,
            note: t.note,
            accounts: [
              for (final a in accounts)
                if (!a.archived || a.id == t.accountId) a,
            ],
            categories: categories,
          ),
        );
    }
  }

  Future<void> _onSubmitted(
    FormSubmitted event,
    Emitter<TransactionFormState> emit,
  ) async {
    if (state.status != FormStatus.editing) return;
    final account = state.account;
    if (account == null) {
      emit(
        state.copyWith(
          showErrors: true,
          failure: const ValidationFailure(ValidationIssue.unknownAccount),
        ),
      );
      return;
    }
    final amountIssue = state.amountIssue;
    if (amountIssue != null) {
      emit(state.copyWith(showErrors: true));
      return;
    }
    if (state.categoryId == null) {
      emit(
        state.copyWith(
          showErrors: true,
          failure: const ValidationFailure(ValidationIssue.unknownCategory),
        ),
      );
      return;
    }

    emit(state.copyWith(status: FormStatus.saving, showErrors: true));
    final result = await _transactions.save(
      Transaction(
        id: state.id!,
        accountId: account.id,
        categoryId: state.categoryId,
        kind: state.kind,
        amount: Money(state.amountMinor!, account.currency),
        date: state.date,
        note: state.note,
      ),
    );
    emit(switch (result) {
      Ok() => state.copyWith(status: FormStatus.saved),
      Err(:final failure) => state.copyWith(
        status: FormStatus.editing,
        failure: failure,
      ),
    });
  }

  Future<void> _onDelete(
    FormDeleteRequested event,
    Emitter<TransactionFormState> emit,
  ) async {
    if (state.isNew || state.id == null) return;
    emit(state.copyWith(status: FormStatus.saving));
    final result = await _transactions.delete(state.id!);
    emit(switch (result) {
      Ok() => state.copyWith(status: FormStatus.deleted),
      Err(:final failure) => state.copyWith(
        status: FormStatus.editing,
        failure: failure,
      ),
    });
  }
}
