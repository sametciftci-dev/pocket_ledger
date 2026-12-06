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
  String get emptySettingsTitle => 'Settings';

  @override
  String get emptySettingsMessage =>
      'Currency, language, theme and app lock will live here.';
}
