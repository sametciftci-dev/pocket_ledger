import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/demo/demo_seeder.dart';
import 'package:pocket_ledger/core/di/bloc_factory.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/features/accounts/data/drift_account_repository.dart';
import 'package:pocket_ledger/features/budget/data/drift_budget_repository.dart';
import 'package:pocket_ledger/features/categories/data/drift_category_repository.dart';
import 'package:pocket_ledger/features/sync/data/sync_engine.dart';
import 'package:pocket_ledger/features/transactions/data/drift_transaction_repository.dart';

import 'database.dart';
import 'fake_auth.dart';
import 'fake_device_auth.dart';
import 'fake_rates.dart';
import 'fake_settings.dart';
import 'fake_sync_remote.dart';

/// The real repositories on an in-memory database, a fixed clock
/// (2026-12-06 12:00 UTC), predictable ids and fixed exchange rates.
///
/// With [auth], sync is on: a real engine talks to [server], an in-memory
/// one unless given.
class TestApp {
  TestApp({
    FakeRates? rates,
    this.auth,
    FakeSyncRemote? server,
    FakeSettings? settings,
    FakeDeviceAuth? deviceAuth,
  }) : rates = rates ?? FakeRates(),
       server = server ?? FakeSyncRemote(),
       settings = settings ?? FakeSettings(),
       deviceAuth = deviceAuth ?? FakeDeviceAuth() {
    db = testDatabase(clock);
    accounts = DriftAccountRepository(db);
    categories = DriftCategoryRepository(db);
    transactions = DriftTransactionRepository(db);
    budgets = DriftBudgetRepository(db, ids);
    blocs = BlocFactory(
      accounts: accounts,
      categories: categories,
      transactions: transactions,
      budgets: budgets,
      rates: this.rates,
      ids: ids,
      clock: clock,
      settings: this.settings,
      deviceAuth: this.deviceAuth,
      auth: auth,
      syncEngine: auth == null ? null : SyncEngine(db: db, remote: this.server),
    );
  }

  final clock = FakeClock();
  final ids = SequentialIds();
  final FakeRates rates;
  final FakeAuth? auth;
  final FakeSyncRemote server;
  final FakeSettings settings;
  final FakeDeviceAuth deviceAuth;
  late final AppDatabase db;
  late final DriftAccountRepository accounts;
  late final DriftCategoryRepository categories;
  late final DriftTransactionRepository transactions;
  late final DriftBudgetRepository budgets;
  late final BlocFactory blocs;

  /// Six months of sample data, the same every run.
  Future<void> seedDemo([DemoNames names = const DemoNames()]) => DemoSeeder(
    database: db,
    accounts: accounts,
    categories: categories,
    transactions: transactions,
    budgets: budgets,
    ids: ids,
    clock: clock,
  ).seedIfEmpty(names: names);

  Future<void> close() => db.close();

  /// Unmounts the app and closes the database inside a widget test.
  /// Closing has to happen in the test's fake-async zone, with frames
  /// pumped, or drift's stream cleanup never runs and the test hangs.
  Future<void> closeIn(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    // Let drift finish cancelling the screens' query streams.
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 10));
    var closed = false;
    unawaited(close().then((_) => closed = true));
    for (var i = 0; i < 20 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }
}
