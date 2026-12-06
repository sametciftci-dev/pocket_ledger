import 'package:drift/drift.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import '../../features/accounts/data/drift_account_repository.dart';
import '../../features/accounts/domain/account_repository.dart';
import '../../features/budget/data/drift_budget_repository.dart';
import '../../features/budget/domain/budget_repository.dart';
import '../../features/categories/data/drift_category_repository.dart';
import '../../features/categories/domain/category_repository.dart';
import '../../features/rates/data/cached_exchange_rate_repository.dart';
import '../../features/rates/data/frankfurter_client.dart';
import '../../features/rates/domain/exchange_rate_repository.dart';
import '../../features/transactions/data/drift_transaction_repository.dart';
import '../../features/transactions/domain/transaction_repository.dart';
import '../config/app_config.dart';
import '../database/app_database.dart';
import '../database/connection.dart';
import '../demo/demo_seeder.dart';
import '../ids/id_generator.dart';
import '../time/clock.dart';
import 'bloc_factory.dart';

/// The service locator. Only the composition root (this file, `main` and
/// tests) reads it; widgets get their blocs through `BlocProvider` and
/// blocs get repositories through their constructors.
final GetIt getIt = GetIt.instance;

/// Registers every dependency by hand, in order. The whole object graph of
/// the app is in this one function.
///
/// Tests pass an in-memory [database] executor, a fake [clock] and a fake
/// [httpClient].
Future<void> configureDependencies({
  required AppConfig config,
  QueryExecutor? database,
  Clock clock = const SystemClock(),
  IdGenerator ids = const UuidGenerator(),
  http.Client? httpClient,
}) async {
  getIt
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<Clock>(clock)
    ..registerSingleton<IdGenerator>(ids)
    ..registerSingleton<AppDatabase>(
      AppDatabase(
        database ?? openConnection(config.databaseName),
        clock: clock,
      ),
      dispose: (db) => db.close(),
    )
    ..registerSingleton<http.Client>(
      httpClient ?? http.Client(),
      dispose: (c) => c.close(),
    );

  final db = getIt<AppDatabase>();
  getIt
    ..registerSingleton<AccountRepository>(DriftAccountRepository(db))
    ..registerSingleton<CategoryRepository>(DriftCategoryRepository(db))
    ..registerSingleton<TransactionRepository>(DriftTransactionRepository(db))
    ..registerSingleton<BudgetRepository>(DriftBudgetRepository(db, ids))
    ..registerSingleton<ExchangeRateRepository>(
      CachedExchangeRateRepository(db, FrankfurterClient(getIt())),
    )
    ..registerFactory<DemoSeeder>(
      () => DemoSeeder(
        database: db,
        accounts: getIt(),
        categories: getIt(),
        transactions: getIt(),
        budgets: getIt(),
        ids: ids,
        clock: clock,
      ),
    )
    ..registerSingleton<BlocFactory>(
      BlocFactory(
        accounts: getIt(),
        categories: getIt(),
        transactions: getIt(),
        budgets: getIt(),
        rates: getIt(),
        ids: ids,
        clock: clock,
      ),
    );
}

/// Removes every registration and closes the database, for tests.
Future<void> resetDependencies() => getIt.reset();
