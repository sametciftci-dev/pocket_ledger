import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Pocket Ledger'**
  String get appTitle;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get navTransactions;

  /// No description provided for @navBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get navBudget;

  /// No description provided for @navInsights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get navInsights;

  /// No description provided for @accountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accountsTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @openAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get openAccounts;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get openSettings;

  /// Shown when the app runs without a Supabase project.
  ///
  /// In en, this message translates to:
  /// **'Demo mode: data stays on this device'**
  String get demoModeBanner;

  /// No description provided for @emptyOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Your month at a glance'**
  String get emptyOverviewTitle;

  /// No description provided for @emptyOverviewMessage.
  ///
  /// In en, this message translates to:
  /// **'Income, spending and budgets will show up here.'**
  String get emptyOverviewMessage;

  /// No description provided for @emptyTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get emptyTransactionsTitle;

  /// No description provided for @emptyTransactionsMessage.
  ///
  /// In en, this message translates to:
  /// **'Add your first income or expense to get started.'**
  String get emptyTransactionsMessage;

  /// No description provided for @emptyBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'No budget for this month'**
  String get emptyBudgetTitle;

  /// No description provided for @emptyBudgetMessage.
  ///
  /// In en, this message translates to:
  /// **'Set a limit per category to see how much is left.'**
  String get emptyBudgetMessage;

  /// No description provided for @emptyInsightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to chart yet'**
  String get emptyInsightsTitle;

  /// No description provided for @emptyInsightsMessage.
  ///
  /// In en, this message translates to:
  /// **'Charts appear once you have a few transactions.'**
  String get emptyInsightsMessage;

  /// No description provided for @emptyAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet'**
  String get emptyAccountsTitle;

  /// No description provided for @emptyAccountsMessage.
  ///
  /// In en, this message translates to:
  /// **'Add cash or a bank card to track balances.'**
  String get emptyAccountsMessage;

  /// No description provided for @emptySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get emptySettingsTitle;

  /// No description provided for @emptySettingsMessage.
  ///
  /// In en, this message translates to:
  /// **'Currency, language, theme and app lock will live here.'**
  String get emptySettingsMessage;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @uncategorized.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get uncategorized;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @addTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get addTransaction;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @unarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get unarchive;

  /// No description provided for @overviewIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get overviewIncome;

  /// No description provided for @overviewSpending.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
  String get overviewSpending;

  /// No description provided for @overviewNet.
  ///
  /// In en, this message translates to:
  /// **'Left this month'**
  String get overviewNet;

  /// No description provided for @overviewBalance.
  ///
  /// In en, this message translates to:
  /// **'Total balance'**
  String get overviewBalance;

  /// No description provided for @overviewAccountCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No accounts} =1{1 account} other{{count} accounts}}'**
  String overviewAccountCount(int count);

  /// No description provided for @overviewBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get overviewBudget;

  /// No description provided for @overviewRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get overviewRecent;

  /// No description provided for @overviewNoRecent.
  ///
  /// In en, this message translates to:
  /// **'No transactions this month yet.'**
  String get overviewNoRecent;

  /// No description provided for @budgetLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String budgetLeft(String amount);

  /// No description provided for @budgetOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String budgetOver(String amount);

  /// No description provided for @budgetSpentOf.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {limit}'**
  String budgetSpentOf(String spent, String limit);

  /// No description provided for @budgetSpent.
  ///
  /// In en, this message translates to:
  /// **'{amount} spent'**
  String budgetSpent(String amount);

  /// No description provided for @ratesFrom.
  ///
  /// In en, this message translates to:
  /// **'Converted at ECB reference rates of {date}.'**
  String ratesFrom(String date);

  /// No description provided for @ratesStale.
  ///
  /// In en, this message translates to:
  /// **'Offline: using rates of {date}.'**
  String ratesStale(String date);

  /// No description provided for @ratesMissing.
  ///
  /// In en, this message translates to:
  /// **'Amounts in other currencies are left out until exchange rates can be loaded.'**
  String get ratesMissing;

  /// No description provided for @approx.
  ///
  /// In en, this message translates to:
  /// **'approx.'**
  String get approx;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get searchHint;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get filterIncome;

  /// No description provided for @filterExpense.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get filterExpense;

  /// No description provided for @filterAllAccounts.
  ///
  /// In en, this message translates to:
  /// **'All accounts'**
  String get filterAllAccounts;

  /// No description provided for @noResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noResultsTitle;

  /// No description provided for @noResultsMessage.
  ///
  /// In en, this message translates to:
  /// **'Try another search or remove a filter.'**
  String get noResultsMessage;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @transactionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get transactionDeleted;

  /// No description provided for @transactionSaved.
  ///
  /// In en, this message translates to:
  /// **'Transaction saved'**
  String get transactionSaved;

  /// No description provided for @newTransaction.
  ///
  /// In en, this message translates to:
  /// **'New transaction'**
  String get newTransaction;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get editTransaction;

  /// No description provided for @kindExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get kindExpense;

  /// No description provided for @kindIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get kindIncome;

  /// No description provided for @fieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get fieldAmount;

  /// No description provided for @fieldAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get fieldAccount;

  /// No description provided for @fieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get fieldCategory;

  /// No description provided for @fieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fieldDate;

  /// No description provided for @fieldNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get fieldNote;

  /// No description provided for @fieldNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get fieldNoteHint;

  /// No description provided for @deleteTransactionTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction?'**
  String get deleteTransactionTitle;

  /// No description provided for @deleteTransactionMessage.
  ///
  /// In en, this message translates to:
  /// **'It is removed from all totals.'**
  String get deleteTransactionMessage;

  /// No description provided for @transactionNotFound.
  ///
  /// In en, this message translates to:
  /// **'This transaction no longer exists.'**
  String get transactionNotFound;

  /// No description provided for @needAccountFirst.
  ///
  /// In en, this message translates to:
  /// **'Add an account first, then record transactions on it.'**
  String get needAccountFirst;

  /// No description provided for @errNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get errNameEmpty;

  /// No description provided for @errNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use at most {max} characters.'**
  String errNameTooLong(int max);

  /// No description provided for @errAmountNotPositive.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero.'**
  String get errAmountNotPositive;

  /// No description provided for @errAmountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This amount is too large.'**
  String get errAmountTooLarge;

  /// No description provided for @errNoteTooLong.
  ///
  /// In en, this message translates to:
  /// **'Notes can have at most {max} characters.'**
  String errNoteTooLong(int max);

  /// No description provided for @errUnknownAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose an account.'**
  String get errUnknownAccount;

  /// No description provided for @errUnknownCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get errUnknownCategory;

  /// No description provided for @errCategoryKindMismatch.
  ///
  /// In en, this message translates to:
  /// **'This category is for the other kind of entry.'**
  String get errCategoryKindMismatch;

  /// No description provided for @errCurrencyMismatch.
  ///
  /// In en, this message translates to:
  /// **'The currency must match the account\'s currency.'**
  String get errCurrencyMismatch;

  /// No description provided for @errNotFound.
  ///
  /// In en, this message translates to:
  /// **'This item no longer exists.'**
  String get errNotFound;

  /// No description provided for @errStorage.
  ///
  /// In en, this message translates to:
  /// **'Could not save on this device. Please try again.'**
  String get errStorage;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection. Please try again later.'**
  String get errNetwork;

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addAccount;

  /// No description provided for @editAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit account'**
  String get editAccount;

  /// No description provided for @accountName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get accountName;

  /// No description provided for @accountType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get accountType;

  /// No description provided for @accountTypeCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get accountTypeCash;

  /// No description provided for @accountTypeCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get accountTypeCard;

  /// No description provided for @accountCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get accountCurrency;

  /// No description provided for @openingBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get openingBalance;

  /// No description provided for @accountsTotal.
  ///
  /// In en, this message translates to:
  /// **'Total in {currency}'**
  String accountsTotal(String currency);

  /// No description provided for @currencyLocked.
  ///
  /// In en, this message translates to:
  /// **'The currency cannot change once the account has transactions.'**
  String get currencyLocked;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteAccountTitle(String name);

  /// No description provided for @deleteAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'This also deletes all its transactions. To keep them, archive the account instead.'**
  String get deleteAccountMessage;

  /// No description provided for @setLimit.
  ///
  /// In en, this message translates to:
  /// **'Set limit'**
  String get setLimit;

  /// No description provided for @removeLimit.
  ///
  /// In en, this message translates to:
  /// **'Remove limit'**
  String get removeLimit;

  /// No description provided for @limitFor.
  ///
  /// In en, this message translates to:
  /// **'Limit for {category}'**
  String limitFor(String category);

  /// No description provided for @limitAmount.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit'**
  String get limitAmount;

  /// No description provided for @noLimit.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get noLimit;

  /// No description provided for @copyLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Copy last month'**
  String get copyLastMonth;

  /// No description provided for @copiedLimits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to copy} =1{1 limit copied} other{{count} limits copied}}'**
  String copiedLimits(int count);

  /// No description provided for @budgetTotal.
  ///
  /// In en, this message translates to:
  /// **'Total budget'**
  String get budgetTotal;

  /// No description provided for @budgetWithoutLimit.
  ///
  /// In en, this message translates to:
  /// **'Without a limit'**
  String get budgetWithoutLimit;

  /// No description provided for @manageCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get manageCategories;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get categoryName;

  /// No description provided for @categoryIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get categoryIcon;

  /// No description provided for @categoryColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get categoryColor;

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteCategoryTitle(String name);

  /// No description provided for @deleteCategoryMessage.
  ///
  /// In en, this message translates to:
  /// **'Its transactions stay and show as uncategorized. Its budget limits are removed.'**
  String get deleteCategoryMessage;

  /// No description provided for @budgetLimitWarning.
  ///
  /// In en, this message translates to:
  /// **'Close to the limit'**
  String get budgetLimitWarning;

  /// No description provided for @budgetLimitOver.
  ///
  /// In en, this message translates to:
  /// **'Over the limit'**
  String get budgetLimitOver;

  /// No description provided for @insightsByCategory.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get insightsByCategory;

  /// No description provided for @insightsSixMonths.
  ///
  /// In en, this message translates to:
  /// **'Last six months'**
  String get insightsSixMonths;

  /// No description provided for @insightsDaily.
  ///
  /// In en, this message translates to:
  /// **'Spending per day'**
  String get insightsDaily;

  /// No description provided for @legendIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get legendIncome;

  /// No description provided for @legendExpense.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
  String get legendExpense;

  /// No description provided for @chartCategorySummary.
  ///
  /// In en, this message translates to:
  /// **'Spending by category. Largest: {name}, {amount}, {percent} percent.'**
  String chartCategorySummary(String name, String amount, int percent);

  /// No description provided for @chartMonthSummary.
  ///
  /// In en, this message translates to:
  /// **'{month}: income {income}, spending {expense}.'**
  String chartMonthSummary(String month, String income, String expense);

  /// No description provided for @chartDailySummary.
  ///
  /// In en, this message translates to:
  /// **'Highest spending: {amount} on {date}.'**
  String chartDailySummary(String amount, String date);

  /// No description provided for @percentOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String percentOfTotal(int percent);

  /// No description provided for @demoGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get demoGroceries;

  /// No description provided for @demoEatingOut.
  ///
  /// In en, this message translates to:
  /// **'Eating out'**
  String get demoEatingOut;

  /// No description provided for @demoTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get demoTransport;

  /// No description provided for @demoHousing.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get demoHousing;

  /// No description provided for @demoUtilities.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get demoUtilities;

  /// No description provided for @demoShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get demoShopping;

  /// No description provided for @demoHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get demoHealth;

  /// No description provided for @demoEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get demoEntertainment;

  /// No description provided for @demoSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get demoSalary;

  /// No description provided for @demoSideIncome.
  ///
  /// In en, this message translates to:
  /// **'Side income'**
  String get demoSideIncome;

  /// No description provided for @demoWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get demoWallet;

  /// No description provided for @demoDebitCard.
  ///
  /// In en, this message translates to:
  /// **'Debit card'**
  String get demoDebitCard;

  /// No description provided for @demoTravelCard.
  ///
  /// In en, this message translates to:
  /// **'Travel card'**
  String get demoTravelCard;

  /// No description provided for @demoNoteSalary.
  ///
  /// In en, this message translates to:
  /// **'Monthly salary'**
  String get demoNoteSalary;

  /// No description provided for @demoNotePass.
  ///
  /// In en, this message translates to:
  /// **'Monthly pass'**
  String get demoNotePass;

  /// No description provided for @demoNoteStreaming.
  ///
  /// In en, this message translates to:
  /// **'Streaming'**
  String get demoNoteStreaming;

  /// Names of the category icons, read as tooltips and by screen readers in the icon picker.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get iconGroceries;

  /// No description provided for @iconEatingOut.
  ///
  /// In en, this message translates to:
  /// **'Eating out'**
  String get iconEatingOut;

  /// No description provided for @iconTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get iconTransport;

  /// No description provided for @iconHousing.
  ///
  /// In en, this message translates to:
  /// **'Housing'**
  String get iconHousing;

  /// No description provided for @iconUtilities.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get iconUtilities;

  /// No description provided for @iconShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get iconShopping;

  /// No description provided for @iconHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get iconHealth;

  /// No description provided for @iconEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get iconEntertainment;

  /// No description provided for @iconTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get iconTravel;

  /// No description provided for @iconEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get iconEducation;

  /// No description provided for @iconGifts.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get iconGifts;

  /// No description provided for @iconPets.
  ///
  /// In en, this message translates to:
  /// **'Pets'**
  String get iconPets;

  /// No description provided for @iconSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get iconSalary;

  /// No description provided for @iconSideIncome.
  ///
  /// In en, this message translates to:
  /// **'Side income'**
  String get iconSideIncome;

  /// No description provided for @iconSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get iconSavings;

  /// No description provided for @iconOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get iconOther;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
