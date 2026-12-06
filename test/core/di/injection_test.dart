import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocket_ledger/core/config/app_config.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/demo/demo_seeder.dart';
import 'package:pocket_ledger/core/di/bloc_factory.dart';
import 'package:pocket_ledger/core/di/injection.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/features/accounts/domain/account_repository.dart';
import 'package:pocket_ledger/features/budget/domain/budget_repository.dart';
import 'package:pocket_ledger/features/categories/domain/category_repository.dart';
import 'package:pocket_ledger/features/lock/domain/device_auth.dart';
import 'package:pocket_ledger/features/rates/domain/exchange_rate_repository.dart';
import 'package:pocket_ledger/features/settings/domain/settings_repository.dart';
import 'package:pocket_ledger/features/sync/data/sync_engine.dart';
import 'package:pocket_ledger/features/sync/domain/auth_repository.dart';
import 'package:pocket_ledger/features/transactions/domain/transaction_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../helpers/fake_device_auth.dart';
import '../../helpers/fake_settings.dart';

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
      settings: FakeSettings(),
      deviceAuth: FakeDeviceAuth(),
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
    expect(getIt<SettingsRepository>(), isA<FakeSettings>());
    expect(getIt<DeviceAuth>(), isA<FakeDeviceAuth>());
  });

  test('registers sync only with a Supabase client', () async {
    await configureDependencies(
      config: const AppConfig(),
      database: NativeDatabase.memory(),
      httpClient: MockClient((_) async => http.Response('', 500)),
      settings: FakeSettings(),
      deviceAuth: FakeDeviceAuth(),
    );
    expect(getIt.isRegistered<AuthRepository>(), isFalse);
    expect(getIt.isRegistered<SyncEngine>(), isFalse);
    expect(getIt<BlocFactory>().hasSync, isFalse);
    expect(getIt<BlocFactory>().sync(), isNull);
    expect(getIt<BlocFactory>().signIn(), isNull);
    await resetDependencies();

    final client = SupabaseClient('https://example.supabase.co', 'key');
    addTearDown(client.dispose);
    await configureDependencies(
      config: const AppConfig(
        supabaseUrl: 'https://example.supabase.co',
        supabasePublishableKey: 'key',
      ),
      supabase: client,
      database: NativeDatabase.memory(),
      httpClient: MockClient((_) async => http.Response('', 500)),
      settings: FakeSettings(),
      deviceAuth: FakeDeviceAuth(),
    );
    expect(getIt<AuthRepository>(), isNotNull);
    expect(getIt<SyncEngine>(), isNotNull);
    expect(getIt<BlocFactory>().hasSync, isTrue);
    final cubit = getIt<BlocFactory>().signIn()!;
    await cubit.close();
  });
}
