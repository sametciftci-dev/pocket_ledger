// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pocket Ledger';

  @override
  String get navOverview => 'Overview';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get navBudget => 'Budget';

  @override
  String get navInsights => 'Insights';

  @override
  String get accountsTitle => 'Accounts';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get openAccounts => 'Accounts';

  @override
  String get openSettings => 'Settings';

  @override
  String get demoModeBanner => 'Demo mode: data stays on this device';

  @override
  String get emptyOverviewTitle => 'Your month at a glance';

  @override
  String get emptyOverviewMessage =>
      'Income, spending and budgets will show up here.';

  @override
  String get emptyTransactionsTitle => 'No transactions yet';

  @override
  String get emptyTransactionsMessage =>
      'Add your first income or expense to get started.';

  @override
  String get emptyBudgetTitle => 'No budget for this month';

  @override
  String get emptyBudgetMessage =>
      'Set a limit per category to see how much is left.';

  @override
  String get emptyInsightsTitle => 'Nothing to chart yet';

  @override
  String get emptyInsightsMessage =>
      'Charts appear once you have a few transactions.';

  @override
  String get emptyAccountsTitle => 'No accounts yet';

  @override
  String get emptyAccountsMessage =>
      'Add cash or a bank card to track balances.';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get seeAll => 'See all';

  @override
  String get uncategorized => 'Uncategorized';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get addTransaction => 'Add transaction';

  @override
  String get archived => 'Archived';

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Restore';

  @override
  String get overviewIncome => 'Income';

  @override
  String get overviewSpending => 'Spending';

  @override
  String get overviewNet => 'Left this month';

  @override
  String get overviewBalance => 'Total balance';

  @override
  String overviewAccountCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '1 account',
      zero: 'No accounts',
    );
    return '$_temp0';
  }

  @override
  String get overviewBudget => 'Budget';

  @override
  String get overviewRecent => 'Recent';

  @override
  String get overviewNoRecent => 'No transactions this month yet.';

  @override
  String budgetLeft(String amount) {
    return '$amount left';
  }

  @override
  String budgetOver(String amount) {
    return '$amount over';
  }

  @override
  String budgetSpentOf(String spent, String limit) {
    return '$spent of $limit';
  }

  @override
  String budgetSpent(String amount) {
    return '$amount spent';
  }

  @override
  String ratesFrom(String date) {
    return 'Converted at ECB reference rates of $date.';
  }

  @override
  String ratesStale(String date) {
    return 'Offline: using rates of $date.';
  }

  @override
  String get ratesMissing =>
      'Amounts in other currencies are left out until exchange rates can be loaded.';

  @override
  String get approx => 'approx.';

  @override
  String get searchHint => 'Search notes';

  @override
  String get filterAll => 'All';

  @override
  String get filterIncome => 'Income';

  @override
  String get filterExpense => 'Expenses';

  @override
  String get filterAllAccounts => 'All accounts';

  @override
  String get noResultsTitle => 'No matches';

  @override
  String get noResultsMessage => 'Try another search or remove a filter.';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get transactionDeleted => 'Transaction deleted';

  @override
  String get transactionSaved => 'Transaction saved';

  @override
  String get newTransaction => 'New transaction';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get kindExpense => 'Expense';

  @override
  String get kindIncome => 'Income';

  @override
  String get fieldAmount => 'Amount';

  @override
  String get fieldAccount => 'Account';

  @override
  String get fieldCategory => 'Category';

  @override
  String get fieldDate => 'Date';

  @override
  String get fieldNote => 'Note';

  @override
  String get fieldNoteHint => 'Optional';

  @override
  String get deleteTransactionTitle => 'Delete this transaction?';

  @override
  String get deleteTransactionMessage => 'It is removed from all totals.';

  @override
  String get transactionNotFound => 'This transaction no longer exists.';

  @override
  String get needAccountFirst =>
      'Add an account first, then record transactions on it.';

  @override
  String get errNameEmpty => 'Enter a name.';

  @override
  String errNameTooLong(int max) {
    return 'Use at most $max characters.';
  }

  @override
  String get errAmountNotPositive => 'Enter an amount above zero.';

  @override
  String get errAmountTooLarge => 'This amount is too large.';

  @override
  String errNoteTooLong(int max) {
    return 'Notes can have at most $max characters.';
  }

  @override
  String get errUnknownAccount => 'Choose an account.';

  @override
  String get errUnknownCategory => 'Choose a category.';

  @override
  String get errCategoryKindMismatch =>
      'This category is for the other kind of entry.';

  @override
  String get errCurrencyMismatch =>
      'The currency must match the account\'s currency.';

  @override
  String get errNotFound => 'This item no longer exists.';

  @override
  String get errStorage => 'Could not save on this device. Please try again.';

  @override
  String get errNetwork => 'No connection. Please try again later.';

  @override
  String get addAccount => 'Add account';

  @override
  String get editAccount => 'Edit account';

  @override
  String get accountName => 'Name';

  @override
  String get accountType => 'Type';

  @override
  String get accountTypeCash => 'Cash';

  @override
  String get accountTypeCard => 'Card';

  @override
  String get accountCurrency => 'Currency';

  @override
  String get openingBalance => 'Opening balance';

  @override
  String accountsTotal(String currency) {
    return 'Total in $currency';
  }

  @override
  String get currencyLocked =>
      'The currency cannot change once the account has transactions.';

  @override
  String deleteAccountTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteAccountMessage =>
      'This also deletes all its transactions. To keep them, archive the account instead.';

  @override
  String get setLimit => 'Set limit';

  @override
  String get removeLimit => 'Remove limit';

  @override
  String limitFor(String category) {
    return 'Limit for $category';
  }

  @override
  String get limitAmount => 'Monthly limit';

  @override
  String get noLimit => 'No limit';

  @override
  String get copyLastMonth => 'Copy last month';

  @override
  String copiedLimits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count limits copied',
      one: '1 limit copied',
      zero: 'Nothing to copy',
    );
    return '$_temp0';
  }

  @override
  String get budgetTotal => 'Total budget';

  @override
  String get budgetWithoutLimit => 'Without a limit';

  @override
  String get manageCategories => 'Categories';

  @override
  String get addCategory => 'Add category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get categoryName => 'Name';

  @override
  String get categoryIcon => 'Icon';

  @override
  String get categoryColor => 'Colour';

  @override
  String deleteCategoryTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteCategoryMessage =>
      'Its transactions stay and show as uncategorized. Its budget limits are removed.';

  @override
  String get budgetLimitWarning => 'Close to the limit';

  @override
  String get budgetLimitOver => 'Over the limit';

  @override
  String get insightsByCategory => 'Spending by category';

  @override
  String get insightsSixMonths => 'Last six months';

  @override
  String get insightsDaily => 'Spending per day';

  @override
  String get legendIncome => 'Income';

  @override
  String get legendExpense => 'Spending';

  @override
  String chartCategorySummary(String name, String amount, int percent) {
    return 'Spending by category. Largest: $name, $amount, $percent percent.';
  }

  @override
  String chartMonthSummary(String month, String income, String expense) {
    return '$month: income $income, spending $expense.';
  }

  @override
  String chartDailySummary(String amount, String date) {
    return 'Highest spending: $amount on $date.';
  }

  @override
  String percentOfTotal(int percent) {
    return '$percent%';
  }

  @override
  String get demoGroceries => 'Groceries';

  @override
  String get demoEatingOut => 'Eating out';

  @override
  String get demoTransport => 'Transport';

  @override
  String get demoHousing => 'Rent';

  @override
  String get demoUtilities => 'Utilities';

  @override
  String get demoShopping => 'Shopping';

  @override
  String get demoHealth => 'Health';

  @override
  String get demoEntertainment => 'Entertainment';

  @override
  String get demoSalary => 'Salary';

  @override
  String get demoSideIncome => 'Side income';

  @override
  String get demoWallet => 'Wallet';

  @override
  String get demoDebitCard => 'Debit card';

  @override
  String get demoTravelCard => 'Travel card';

  @override
  String get demoNoteSalary => 'Monthly salary';

  @override
  String get demoNotePass => 'Monthly pass';

  @override
  String get demoNoteStreaming => 'Streaming';

  @override
  String get iconGroceries => 'Groceries';

  @override
  String get iconEatingOut => 'Eating out';

  @override
  String get iconTransport => 'Transport';

  @override
  String get iconHousing => 'Housing';

  @override
  String get iconUtilities => 'Utilities';

  @override
  String get iconShopping => 'Shopping';

  @override
  String get iconHealth => 'Health';

  @override
  String get iconEntertainment => 'Entertainment';

  @override
  String get iconTravel => 'Travel';

  @override
  String get iconEducation => 'Education';

  @override
  String get iconGifts => 'Gifts';

  @override
  String get iconPets => 'Pets';

  @override
  String get iconSalary => 'Salary';

  @override
  String get iconSideIncome => 'Side income';

  @override
  String get iconSavings => 'Savings';

  @override
  String get iconOther => 'Other';

  @override
  String get errAuthInvalidCredentials => 'Wrong email or password.';

  @override
  String get errAuthEmailNotConfirmed =>
      'Confirm your email address first, with the link we sent.';

  @override
  String get errAuthEmailTaken => 'An account with this email already exists.';

  @override
  String get errAuthWeakPassword => 'Choose a longer or less common password.';

  @override
  String get errAuthInvalidEmail => 'Enter a valid email address.';

  @override
  String get errAuthSessionExpired => 'Your session has ended. Sign in again.';

  @override
  String get errAuthUnknown => 'Signing in did not work. Try again later.';

  @override
  String get settingsSync => 'Sync';

  @override
  String get syncDemoMode =>
      'This demo keeps its data on this device. Sync needs a Supabase project; the README explains how to set one up.';

  @override
  String get syncSignedOutTitle => 'Sync is off';

  @override
  String get syncSignedOutMessage =>
      'Sign in to have your data on all your devices. Until then it stays on this device.';

  @override
  String get syncSignIn => 'Sign in';

  @override
  String get syncSignOut => 'Sign out';

  @override
  String get syncNow => 'Sync now';

  @override
  String syncSignedInAs(String email) {
    return 'Signed in as $email';
  }

  @override
  String get syncStatusSyncing => 'Syncing…';

  @override
  String syncStatusLast(String time) {
    return 'Last synced $time';
  }

  @override
  String get syncStatusNever => 'Not synced yet';

  @override
  String get syncStatusOffline =>
      'Offline. Changes are kept on this device and sent later.';

  @override
  String get syncStatusRejected =>
      'The server did not accept some changes. They will be tried again.';

  @override
  String get syncStatusSignInAgain => 'Sign in again to continue syncing.';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting to be sent',
      one: '1 change waiting to be sent',
      zero: 'No changes waiting',
    );
    return '$_temp0';
  }

  @override
  String syncConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes were replaced by newer ones from other devices',
      one: '1 change was replaced by a newer one from another device',
    );
    return '$_temp0';
  }

  @override
  String get syncSignOutTitle => 'Sign out?';

  @override
  String get syncSignOutMessage =>
      'Your data is removed from this device. It stays in your account and comes back when you sign in.';

  @override
  String syncSignOutPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes have not been sent yet and will be lost.',
      one: '1 change has not been sent yet and will be lost.',
    );
    return '$_temp0';
  }

  @override
  String get authSignUpTitle => 'Create account';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String authPasswordTooShort(int min) {
    return 'Use at least $min characters.';
  }

  @override
  String get authToSignUp => 'No account yet? Create one';

  @override
  String get authToSignIn => 'Already have an account? Sign in';

  @override
  String get authConfirmationSent =>
      'Check your inbox: confirm your address with the link we sent, then sign in.';

  @override
  String get authLocalDataNote =>
      'Data already on this device is added to your account.';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get syncSignOutSyncFirst => 'Sync first';

  @override
  String get syncSignOutAnyway => 'Sign out anyway';

  @override
  String get syncSignOutSyncFailed =>
      'Not all changes could be sent, so you are still signed in.';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsMainCurrency => 'Main currency';

  @override
  String get settingsMainCurrencyHint =>
      'Totals across accounts are shown in this currency.';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'Device language';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'Device setting';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsAppLock => 'App lock';

  @override
  String get settingsAppLockHint =>
      'Ask for Face ID, fingerprint or the device passcode to open the app.';

  @override
  String get settingsAppLockReason => 'Confirm to turn on the app lock';

  @override
  String get settingsAppLockUnavailable =>
      'Set up a passcode or biometrics on this device to use the app lock.';

  @override
  String get lockTitle => 'Pocket Ledger is locked';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockReason => 'Unlock Pocket Ledger';

  @override
  String get lockFailed => 'Not recognized. Try again.';

  @override
  String get lockLockedOut =>
      'Too many attempts. Try again later, or unlock the device with its passcode first.';

  @override
  String get currencyEur => 'Euro';

  @override
  String get currencyUsd => 'US dollar';

  @override
  String get currencyGbp => 'British pound';

  @override
  String get currencyChf => 'Swiss franc';

  @override
  String get currencyTry => 'Turkish lira';

  @override
  String get currencyPln => 'Polish złoty';

  @override
  String get currencySek => 'Swedish krona';

  @override
  String get currencyJpy => 'Japanese yen';
}
