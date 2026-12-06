import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/features/accounts/data/drift_account_repository.dart';
import 'package:pocket_ledger/features/categories/data/drift_category_repository.dart';
import 'package:pocket_ledger/features/sync/data/sync_engine.dart';
import 'package:pocket_ledger/features/sync/domain/sync_remote.dart';
import 'package:pocket_ledger/features/transactions/data/drift_transaction_repository.dart';

import '../../../helpers/database.dart';
import '../../../helpers/fake_sync_remote.dart';
import '../../../helpers/fixtures.dart';

/// One phone or browser: its own database, repositories and engine, on a
/// shared server.
class Device {
  Device(FakeSyncRemote server, {DateTime? now, int batchSize = 200})
    : clock = FakeClock(now ?? DateTime.utc(2026, 12, 6, 12)) {
    db = testDatabase(clock);
    accounts = DriftAccountRepository(db);
    categories = DriftCategoryRepository(db);
    transactions = DriftTransactionRepository(db);
    engine = SyncEngine(
      db: db,
      remote: server,
      random: Random(1),
      batchSize: batchSize,
    );
  }

  final FakeClock clock;
  late final AppDatabase db;
  late final DriftAccountRepository accounts;
  late final DriftCategoryRepository categories;
  late final DriftTransactionRepository transactions;
  late final SyncEngine engine;

  Future<List<OutboxRow>> outbox() => db.select(db.outbox).get();
  Future<String> accountName(String id) async =>
      (await accounts.getAccounts()).firstWhere((a) => a.id == id).name;
}

void main() {
  late FakeSyncRemote server;
  late Device phone;
  late Device laptop;

  setUp(() {
    server = FakeSyncRemote();
    phone = Device(server);
    laptop = Device(server);
  });
  tearDown(() async {
    await phone.db.close();
    await laptop.db.close();
  });

  group('push', () {
    test(
      'sends queued records in server columns and empties the outbox',
      () async {
        await phone.accounts.save(account('a1', opening: 500));
        await phone.categories.save(category('c1'));
        await phone.transactions.save(tx('t1', minor: 250, note: 'Bread'));

        final report = await phone.engine.sync();

        expect(report, const SyncReport(pushed: 3));
        expect(await phone.outbox(), isEmpty);
        expect(server.record('accounts', 'a1'), containsPair('name', 'Card'));
        expect(
          server.record('accounts', 'a1'),
          containsPair('opening_balance_minor', 500),
        );
        expect(
          server.record('transactions', 't1'),
          containsPair('note', 'Bread'),
        );
        expect(
          server.record('transactions', 't1'),
          containsPair('amount_minor', 250),
        );
      },
    );

    test('sends tombstones, so deletes reach other devices', () async {
      await phone.accounts.save(account('a1'));
      await phone.engine.sync();
      await laptop.engine.sync();
      expect(await laptop.accounts.getAccounts(), hasLength(1));

      phone.clock.advance(const Duration(minutes: 1));
      await phone.accounts.delete('a1');
      await phone.engine.sync();
      await laptop.engine.sync();

      expect(server.record('accounts', 'a1')!['deleted_at'], isNotNull);
      expect(await laptop.accounts.getAccounts(), isEmpty);
    });

    test('sends in batches', () async {
      final device = Device(server, batchSize: 2);
      addTearDown(device.db.close);
      for (var i = 0; i < 5; i++) {
        await device.accounts.save(account('a$i'));
      }
      await device.engine.sync();
      expect(server.calls.where((c) => c.startsWith('push')), [
        'push accounts 2',
        'push accounts 2',
        'push accounts 1',
      ]);
      expect(await device.outbox(), isEmpty);
    });

    test('keeps a record queued if it changed while being sent', () async {
      await phone.accounts.save(account('a1'));
      final entry = (await phone.outbox()).single;
      // Simulate a save between reading the outbox and the server's answer:
      // the record is newer than what was sent.
      server.failNext = null;
      final remote = _SaveDuringPush(server, () async {
        phone.clock.advance(const Duration(seconds: 1));
        await phone.accounts.save(account('a1', name: 'Renamed'));
      });
      final engine = SyncEngine(db: phone.db, remote: remote);

      await engine.sync();

      final queued = (await phone.outbox()).single;
      expect(queued.recordId, 'a1');
      expect(queued.queuedAt, greaterThan(entry.queuedAt));
      expect(server.record('accounts', 'a1')!['name'], 'Card');

      await phone.engine.sync();
      expect(server.record('accounts', 'a1')!['name'], 'Renamed');
      expect(await phone.outbox(), isEmpty);
    });
  });

  group('pull', () {
    test('writes other devices\' records without sending them back', () async {
      await phone.accounts.save(account('a1', name: 'Wallet'));
      await phone.categories.save(category('c1'));
      await phone.transactions.save(tx('t1'));
      await phone.engine.sync();
      server.calls.clear();

      final report = await laptop.engine.sync();

      expect(report.pulled, 3);
      expect(report.pushed, 0);
      expect(await laptop.accountName('a1'), 'Wallet');
      expect(await laptop.transactions.getById('t1'), isNotNull);
      expect(await laptop.outbox(), isEmpty);
      expect(server.calls.where((c) => c.startsWith('push')), isEmpty);
    });

    test('asks only for records after the last seq it saw', () async {
      await phone.accounts.save(account('a1'));
      await phone.engine.sync();
      await laptop.engine.sync();
      server.calls.clear();

      await laptop.engine.sync();

      expect(server.calls, contains('pull accounts 1'));
      expect((await laptop.engine.sync()).pulled, 0);
    });

    test('reads every page', () async {
      for (var i = 0; i < 5; i++) {
        await phone.accounts.save(account('a$i'));
      }
      await phone.engine.sync();
      final small = Device(server, batchSize: 2);
      addTearDown(small.db.close);

      expect((await small.engine.sync()).pulled, 5);
      expect(await small.accounts.getAccounts(), hasLength(5));
    });

    test('skips its own records when they come back', () async {
      await phone.accounts.save(account('a1'));
      await phone.engine.sync();
      final report = await phone.engine.sync();
      expect(report.pulled, 0);
      expect(report.conflicts, 0);
    });
  });

  group('conflicts: the last writer wins', () {
    test(
      'a newer change from another device replaces a pending older one',
      () async {
        await phone.accounts.save(account('a1'));
        await phone.engine.sync();
        await laptop.engine.sync();

        // Both rename offline; the laptop's change is later.
        phone.clock.advance(const Duration(minutes: 1));
        await phone.accounts.save(account('a1', name: 'Phone name'));
        laptop.clock.advance(const Duration(minutes: 2));
        await laptop.accounts.save(account('a1', name: 'Laptop name'));

        await laptop.engine.sync();
        final report = await phone.engine.sync();

        expect(report.conflicts, 1);
        expect(await phone.accountName('a1'), 'Laptop name');
        expect(server.record('accounts', 'a1')!['name'], 'Laptop name');
        expect(await phone.outbox(), isEmpty);

        final conflict = await phone.db
            .select(phone.db.syncConflicts)
            .getSingle();
        expect(conflict.recordId, 'a1');
        expect((jsonDecode(conflict.localJson) as Map)['name'], 'Phone name');
        expect((jsonDecode(conflict.remoteJson) as Map)['name'], 'Laptop name');
      },
    );

    test('a newer local change wins over an older one on the server', () async {
      await phone.accounts.save(account('a1'));
      await phone.engine.sync();
      await laptop.engine.sync();

      laptop.clock.advance(const Duration(minutes: 1));
      await laptop.accounts.save(account('a1', name: 'Older'));
      phone.clock.advance(const Duration(minutes: 2));
      await phone.accounts.save(account('a1', name: 'Newer'));

      await laptop.engine.sync();
      final report = await phone.engine.sync();
      await laptop.engine.sync();

      expect(report.conflicts, 0);
      expect(server.record('accounts', 'a1')!['name'], 'Newer');
      expect(await laptop.accountName('a1'), 'Newer');
      expect(await phone.accountName('a1'), 'Newer');
    });
  });

  group('errors and retries', () {
    test(
      'offline: stops, keeps the outbox and waits before retrying',
      () async {
        await phone.accounts.save(account('a1'));
        server.rejectTable['accounts'] = const SyncException(
          SyncErrorKind.network,
        );

        final report = await phone.engine.sync();

        expect(report.error?.kind, SyncErrorKind.network);
        final entry = (await phone.outbox()).single;
        expect(entry.attempts, 1);
        expect(entry.lastError, contains('network'));
        final wait = entry.nextAttemptAt! - phone.db.nowMs();
        expect(wait, inInclusiveRange(4000, 6000));
        expect(await phone.engine.lastSyncedAt(), isNull);

        // Not due yet: nothing is sent.
        server.rejectTable.clear();
        server.calls.clear();
        await phone.engine.sync();
        expect(server.calls.where((c) => c.startsWith('push')), isEmpty);

        phone.clock.advance(const Duration(seconds: 7));
        expect((await phone.engine.sync()).pushed, 1);
        expect(await phone.outbox(), isEmpty);
      },
    );

    test('a rejected table does not hold up the others', () async {
      await phone.accounts.save(account('a1'));
      await phone.categories.save(category('c1'));
      server.rejectTable['accounts'] = const SyncException(
        SyncErrorKind.rejected,
        'check constraint',
      );

      final report = await phone.engine.sync();

      expect(report.error?.kind, SyncErrorKind.rejected);
      expect(report.pushed, 1);
      expect(server.record('categories', 'c1'), isNotNull);
      expect((await phone.outbox()).single.entity, 'accounts');
    });

    test('a failed pull stops the run before anything is pushed', () async {
      await phone.accounts.save(account('a1'));
      server.failNext = const SyncException(SyncErrorKind.unauthorized);

      final report = await phone.engine.sync();

      expect(report.error?.kind, SyncErrorKind.unauthorized);
      expect(await phone.outbox(), hasLength(1));
    });

    test('backoff doubles up to an hour, with ±20% jitter', () {
      final engine = SyncEngine(
        db: phone.db,
        remote: server,
        random: Random(3),
      );
      for (final (attempt, seconds) in [(1, 5), (2, 10), (3, 20), (12, 3600)]) {
        final ms = engine.backoff(attempt).inMilliseconds;
        expect(ms, inInclusiveRange(seconds * 800, seconds * 1200));
      }
    });

    test('records the time of the last complete sync', () async {
      await phone.engine.sync();
      expect(await phone.engine.lastSyncedAt(), DateTime.utc(2026, 12, 6, 12));
    });
  });

  group('owner of the local data', () {
    test('the first user adopts data made before signing in', () async {
      await phone.accounts.save(account('a1'));
      expect(await phone.engine.prepareFor('user-1'), isFalse);
      expect(await phone.engine.prepareFor('user-1'), isFalse);
      expect((await phone.engine.sync()).pushed, 1);
    });

    test('another user\'s data is removed, never pushed', () async {
      await phone.engine.prepareFor('user-1');
      await phone.accounts.save(account('a1'));
      await phone.db
          .into(phone.db.syncConflicts)
          .insert(
            SyncConflictsCompanion.insert(
              entity: 'accounts',
              recordId: 'a1',
              localJson: '{}',
              remoteJson: '{}',
              detectedAt: 0,
            ),
          );

      expect(await phone.engine.prepareFor('user-2'), isTrue);

      expect(await phone.accounts.getAccounts(), isEmpty);
      expect(await phone.outbox(), isEmpty);
      expect(await phone.db.select(phone.db.syncConflicts).get(), isEmpty);
      expect((await phone.engine.sync()).pushed, 0);
      expect(server.record('accounts', 'a1'), isNull);
    });
  });
}

/// Runs [during] after the server stored the push but before the engine
/// handles the answer.
class _SaveDuringPush implements SyncRemote {
  _SaveDuringPush(this.inner, this.during);

  final SyncRemote inner;
  final Future<void> Function() during;
  var _done = false;

  @override
  Future<void> push(String table, List<Map<String, Object?>> records) async {
    await inner.push(table, records);
    if (!_done) {
      _done = true;
      await during();
    }
  }

  @override
  Future<List<Map<String, Object?>>> pull(
    String table, {
    required int afterSeq,
    required int limit,
  }) => inner.pull(table, afterSeq: afterSeq, limit: limit);
}
