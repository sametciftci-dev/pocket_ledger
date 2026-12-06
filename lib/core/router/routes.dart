/// Route paths, in one place so links and tests share them.
abstract final class Routes {
  static const overview = '/overview';
  static const transactions = '/transactions';
  static const budget = '/budget';
  static const insights = '/insights';
  static const accounts = '/accounts';
  static const settings = '/settings';

  /// Sign in for sync, above everything else.
  static const signIn = '/settings/sign-in';

  /// The editor for a new transaction, above the tabs.
  static const newTransaction = '/transactions/new';

  /// The editor for transaction [id].
  static String transaction(String id) => '/transactions/edit/$id';
}
