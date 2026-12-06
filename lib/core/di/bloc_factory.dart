import '../../features/accounts/domain/account_repository.dart';
import '../../features/accounts/presentation/accounts_cubit.dart';
import '../../features/budget/domain/budget_repository.dart';
import '../../features/budget/presentation/budget_cubit.dart';
import '../../features/categories/domain/category_repository.dart';
import '../../features/insights/presentation/insights_cubit.dart';
import '../../features/lock/domain/device_auth.dart';
import '../../features/lock/presentation/app_lock_cubit.dart';
import '../../features/overview/presentation/overview_cubit.dart';
import '../../features/rates/domain/exchange_rate_repository.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../../features/settings/presentation/app_settings_cubit.dart';
import '../../features/sync/data/sync_engine.dart';
import '../../features/sync/domain/auth_repository.dart';
import '../../features/sync/presentation/sign_in_cubit.dart';
import '../../features/sync/presentation/sync_bloc.dart';
import '../../features/transactions/domain/transaction_repository.dart';
import '../../features/transactions/presentation/transaction_form_bloc.dart';
import '../../features/transactions/presentation/transactions_bloc.dart';
import '../ids/id_generator.dart';
import '../money/currency.dart';
import '../time/clock.dart';
import '../time/local_date.dart';

/// Builds the screens' blocs with their repositories. It is created in the
/// composition root and handed to the widget tree, so widgets never read
/// the service locator; tests can build it from fakes.
class BlocFactory {
  const BlocFactory({
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.budgets,
    required this.rates,
    required this.ids,
    required this.clock,
    required this.settings,
    required this.deviceAuth,
    this.auth,
    this.syncEngine,
  });

  final AccountRepository accounts;
  final CategoryRepository categories;
  final TransactionRepository transactions;
  final BudgetRepository budgets;
  final ExchangeRateRepository rates;
  final IdGenerator ids;
  final Clock clock;
  final SettingsRepository settings;
  final DeviceAuth deviceAuth;

  /// Sign-in and sync; both null in demo mode, where sync is off.
  final AuthRepository? auth;
  final SyncEngine? syncEngine;

  bool get hasSync => auth != null && syncEngine != null;

  OverviewCubit overview(Currency mainCurrency) => OverviewCubit(
    transactions: transactions,
    accounts: accounts,
    categories: categories,
    budgets: budgets,
    rates: rates,
    clock: clock,
    mainCurrency: mainCurrency,
  );

  TransactionsBloc transactionList() => TransactionsBloc(
    transactions: transactions,
    accounts: accounts,
    categories: categories,
    month: YearMonth.of(clock.now()),
  );

  TransactionFormBloc transactionForm(String locale) => TransactionFormBloc(
    transactions: transactions,
    accounts: accounts,
    categories: categories,
    ids: ids,
    clock: clock,
    locale: locale,
  );

  AccountsCubit accountList(Currency mainCurrency) => AccountsCubit(
    accounts: accounts,
    rates: rates,
    ids: ids,
    mainCurrency: mainCurrency,
  );

  BudgetCubit budget(Currency mainCurrency) => BudgetCubit(
    budgets: budgets,
    categories: categories,
    transactions: transactions,
    rates: rates,
    ids: ids,
    clock: clock,
    mainCurrency: mainCurrency,
  );

  InsightsCubit insights(Currency mainCurrency) => InsightsCubit(
    transactions: transactions,
    categories: categories,
    rates: rates,
    clock: clock,
    mainCurrency: mainCurrency,
  );

  /// Null in demo mode.
  SyncBloc? sync() => hasSync
      ? (SyncBloc(auth: auth!, engine: syncEngine!)..add(const SyncStarted()))
      : null;

  /// Null in demo mode.
  SignInCubit? signIn() => auth == null ? null : SignInCubit(auth!);

  AppSettingsCubit appSettings(AppSettings initial) =>
      AppSettingsCubit(settings, initial);

  AppLockCubit appLock({required bool enabled}) =>
      AppLockCubit(auth: deviceAuth, clock: clock, enabled: enabled);
}
