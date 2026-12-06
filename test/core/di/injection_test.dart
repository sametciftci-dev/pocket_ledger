import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocket_ledger/core/config/app_config.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/demo/demo_seeder.dart';
import 'package:pocket_ledger/core/di/injection.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/features/accounts/domain/account_repository.dart';
import 'package:pocket_ledger/features/budget/domain/budget_repository.dart';
import 'package:pocket_ledger/features/categories/domain/category_repository.dart';
import 'package:pocket_ledger/features/rates/domain/exchange_rate_repository.dart';
import 'package:pocket_ledger/features/transactions/domain/transaction_repository.dart';

void main() {
  tearDown(resetDependencies);

  test('registers the whole graph', () async {
    const config = AppConfig(supabaseUrl: 'u', supabasePublishableKey: 'k');
    final clock = FakeClock();
    await configureDependencies(
      config: config,
      database: NativeDatabase.memory(),
      clock: clock,
      httpClient: MockClient((_) async => http.Response('', 500)),
    );

    expect(getIt<AppConfig>(), config);
    expect(getIt<Clock>(), same(clock));
    expect(getIt<AppDatabase>().clock, same(clock));
    expect(getIt<AccountRepository>(), isNotNull);
    expect(getIt<CategoryRepository>(), isNotNull);
    expect(getIt<TransactionRepository>(), isNotNull);
    expect(getIt<BudgetRepository>(), isNotNull);
    expect(getIt<ExchangeRateRepository>(), isNotNull);
    expect(getIt<DemoSeeder>(), isNot(same(getIt<DemoSeeder>())));
  });
}
