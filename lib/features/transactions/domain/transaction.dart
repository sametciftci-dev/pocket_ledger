import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import '../../../core/time/local_date.dart';
import '../../categories/domain/category.dart';

/// Money in or out of one account on one day.
final class Transaction extends Equatable {
  const Transaction({
    required this.id,
    required this.accountId,
    required this.categoryId,
    required this.kind,
    required this.amount,
    required this.date,
    this.note = '',
  });

  static const maxNoteLength = 200;

  /// Larger amounts are rejected as a likely typo (10^12 minor units).
  static const maxAmountMinor = 1000000000000;

  final String id;
  final String accountId;

  /// `null` when the category was deleted.
  final String? categoryId;

  final EntryKind kind;

  /// Always positive, in the account's currency; [kind] gives the sign.
  final Money amount;

  final LocalDate date;
  final String note;

  /// The amount with its sign: negative for an expense.
  Money get signedAmount => kind == EntryKind.expense ? -amount : amount;

  Transaction copyWith({
    String? accountId,
    String? categoryId,
    EntryKind? kind,
    Money? amount,
    LocalDate? date,
    String? note,
  }) => Transaction(
    id: id,
    accountId: accountId ?? this.accountId,
    categoryId: categoryId ?? this.categoryId,
    kind: kind ?? this.kind,
    amount: amount ?? this.amount,
    date: date ?? this.date,
    note: note ?? this.note,
  );

  @override
  List<Object?> get props => [
    id,
    accountId,
    categoryId,
    kind,
    amount,
    date,
    note,
  ];
}
