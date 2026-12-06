import 'package:equatable/equatable.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';

enum AccountType { cash, card }

/// A place money is kept: a wallet or a bank card. Every account has one
/// currency; its transactions are in that currency.
final class Account extends Equatable {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.openingBalanceMinor,
    this.archived = false,
  });

  static const maxNameLength = 40;

  final String id;
  final String name;
  final AccountType type;
  final Currency currency;

  /// Balance before the first transaction, in minor units of [currency].
  final int openingBalanceMinor;

  /// Hidden from pickers but kept with its history.
  final bool archived;

  Money get openingBalance => Money(openingBalanceMinor, currency);

  Account copyWith({
    String? name,
    AccountType? type,
    Currency? currency,
    int? openingBalanceMinor,
    bool? archived,
  }) => Account(
    id: id,
    name: name ?? this.name,
    type: type ?? this.type,
    currency: currency ?? this.currency,
    openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
    archived: archived ?? this.archived,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    type,
    currency,
    openingBalanceMinor,
    archived,
  ];
}

/// An account with its current balance.
final class AccountBalance extends Equatable {
  const AccountBalance(this.account, this.balance);

  final Account account;
  final Money balance;

  @override
  List<Object?> get props => [account, balance];
}
