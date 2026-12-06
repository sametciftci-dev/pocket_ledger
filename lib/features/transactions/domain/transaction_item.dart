import 'package:equatable/equatable.dart';

import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import 'transaction.dart';

/// A transaction with its account and category, for lists.
final class TransactionItem extends Equatable {
  const TransactionItem(this.transaction, {this.account, this.category});

  /// Joins [transactions] with their accounts and categories. Missing or
  /// deleted ones are `null` (shown as uncategorized).
  static List<TransactionItem> join(
    List<Transaction> transactions,
    List<Account> accounts,
    List<Category> categories,
  ) {
    final accountBy = {for (final a in accounts) a.id: a};
    final categoryBy = {for (final c in categories) c.id: c};
    return [
      for (final t in transactions)
        TransactionItem(
          t,
          account: accountBy[t.accountId],
          category: categoryBy[t.categoryId],
        ),
    ];
  }

  final Transaction transaction;
  final Account? account;
  final Category? category;

  @override
  List<Object?> get props => [transaction, account, category];
}
