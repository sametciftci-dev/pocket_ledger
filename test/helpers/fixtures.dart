import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/time/local_date.dart';
import 'package:pocket_ledger/features/accounts/domain/account.dart';
import 'package:pocket_ledger/features/categories/domain/category.dart';
import 'package:pocket_ledger/features/transactions/domain/transaction.dart';

Account account(
  String id, {
  String name = 'Card',
  Currency currency = Currency.eur,
  int opening = 0,
  bool archived = false,
}) => Account(
  id: id,
  name: name,
  type: AccountType.card,
  currency: currency,
  openingBalanceMinor: opening,
  archived: archived,
);

Category category(
  String id, {
  String name = 'Groceries',
  EntryKind kind = EntryKind.expense,
  String icon = 'groceries',
  int colorIndex = 0,
}) => Category(
  id: id,
  name: name,
  kind: kind,
  icon: icon,
  colorIndex: colorIndex,
);

Transaction tx(
  String id, {
  String accountId = 'a1',
  String? categoryId = 'c1',
  EntryKind kind = EntryKind.expense,
  int minor = 1000,
  Currency currency = Currency.eur,
  LocalDate? date,
  String note = '',
}) => Transaction(
  id: id,
  accountId: accountId,
  categoryId: categoryId,
  kind: kind,
  amount: Money(minor, currency),
  date: date ?? LocalDate(2026, 12, 6),
  note: note,
);
