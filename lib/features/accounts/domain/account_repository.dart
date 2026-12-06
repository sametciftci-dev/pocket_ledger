import '../../../core/error/result.dart';
import 'account.dart';

abstract interface class AccountRepository {
  /// Accounts that are not deleted, archived ones last, then by name.
  Stream<List<Account>> watchAccounts();

  /// Every account with its balance: the opening balance plus income minus
  /// expenses.
  Stream<List<AccountBalance>> watchBalances();

  /// The accounts of [watchAccounts], read once.
  Future<List<Account>> getAccounts();

  Future<Result<Account>> getById(String id);

  /// Creates the account if [account.id] is new, otherwise updates it.
  /// The currency of an account with transactions cannot change.
  Future<Result<Account>> save(Account account);

  /// Deletes the account and its transactions.
  Future<Result<void>> delete(String id);
}
