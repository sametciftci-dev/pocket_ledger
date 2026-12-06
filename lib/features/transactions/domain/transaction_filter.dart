import 'package:equatable/equatable.dart';

import '../../../core/time/local_date.dart';
import '../../categories/domain/category.dart';

/// Which transactions to list. Empty fields do not filter.
final class TransactionFilter extends Equatable {
  const TransactionFilter({
    this.from,
    this.to,
    this.accountId,
    this.categoryId,
    this.kind,
    this.search = '',
  });

  /// All transactions in [month].
  factory TransactionFilter.month(YearMonth month) =>
      TransactionFilter(from: month.firstDay, to: month.lastDay);

  /// First day, inclusive.
  final LocalDate? from;

  /// Last day, inclusive.
  final LocalDate? to;

  final String? accountId;
  final String? categoryId;
  final EntryKind? kind;

  /// Matches the note, case-insensitively, in any language. (SQLite's
  /// LIKE folds only ASCII letters, so this is applied in Dart.)
  final String search;

  TransactionFilter copyWith({
    LocalDate? from,
    LocalDate? to,
    String? accountId,
    String? categoryId,
    EntryKind? kind,
    String? search,
    bool clearAccount = false,
    bool clearCategory = false,
    bool clearKind = false,
  }) => TransactionFilter(
    from: from ?? this.from,
    to: to ?? this.to,
    accountId: clearAccount ? null : accountId ?? this.accountId,
    categoryId: clearCategory ? null : categoryId ?? this.categoryId,
    kind: clearKind ? null : kind ?? this.kind,
    search: search ?? this.search,
  );

  @override
  List<Object?> get props => [from, to, accountId, categoryId, kind, search];
}
