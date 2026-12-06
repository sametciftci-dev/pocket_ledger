import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/features/accounts/data/drift_account_repository.dart';
import 'package:pocket_ledger/features/sync/data/sync_engine.dart';
import 'package:pocket_ledger/features/sync/domain/sync_remote.dart';
import 'package:pocket_ledger/features/sync/presentation/sync_bloc.dart';

import '../../../helpers/database.dart';
import '../../../helpers/fake_auth.dart';
import '../../../helpers/fake_sync_remote.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/wait.dart';

void main() {
  final ada = FakeAuth.userFor('ada@example.com');
  final bob = FakeAuth.userFor('bob@example.com');

  late FakeClock clock;
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late FakeSyncRemote server;
  late FakeAuth auth;
  late SyncBloc bloc;

  SyncBloc start({Duration interval = const Duration(hours: 1)}) =>
      bloc = SyncBloc(
        auth: auth,
        engine: SyncEngine(db: db, remote: server, random: Random(1)),
        interval: interval,
        changeDelay: const Duration(milliseconds: 20),
      )..add(const SyncStarted());

  setUp(() {
    clock = FakeClock();
    db = testDatabase(clock);
    accounts = DriftAccountRepository(db);
    server = FakeSyncRemote();
    auth = FakeAuth();
  });
  tearDown(() async {
    await bloc.close();
    await auth.dispose();
    await db.close();
  });

  test('stays signed out and sends nothing without a user', () async {
    await accounts.save(account('a1'));
    start();
    final s = await until(bloc, (s) => s.pending == 1);
    expect(s.phase, SyncPhase.signedOut);
    bloc.add(const SyncRequested());
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(server.calls, isEmpty);
    expect(bloc.state.phase, SyncPhase.signedOut);
  });

  test('syncs as soon as a signed-in user is known', () async {
    await accounts.save(account('a1'));
    auth = FakeAuth(user: ada);
    start();

    final s = await until(
      bloc,
      (s) => s.phase == SyncPhase.idle && s.lastSyncedAt != null,
    );
    expect(s.user, ada);
    expect(s.lastSyncedAt, clock.now());
    expect(server.record('accounts', 'a1'), isNotNull);
    await until(bloc, (s) => s.pending == 0);
  });

  test('sends new local changes after a short pause', () async {
    auth = FakeAuth(user: ada);
    start();
    await until(bloc, (s) => s.lastSyncedAt != null);

    await accounts.save(account('a2', name: 'Cash'));
    await until(bloc, (s) => s.pending == 1);
    await until(bloc, (s) => s.pending == 0 && s.phase == SyncPhase.idle);
    expect(server.record('accounts', 'a2'), containsPair('name', 'Cash'));
  });

  test('syncs again on every interval', () async {
    auth = FakeAuth(user: ada);
    start(interval: const Duration(milliseconds: 50));
    await until(bloc, (s) => s.lastSyncedAt != null);
    final before = server.calls.length;
    await Future<void>.delayed(const Duration(milliseconds: 160));
    expect(server.calls.length, greaterThan(before));
  });

  group('reports why a run stopped', () {
    for (final (kind, phase) in [
      (SyncErrorKind.network, SyncPhase.offline),
      (SyncErrorKind.rejected, SyncPhase.rejected),
      (SyncErrorKind.unauthorized, SyncPhase.signInAgain),
    ]) {
      test('${kind.name} → ${phase.name}', () async {
        await accounts.save(account('a1'));
        if (kind == SyncErrorKind.rejected) {
          server.rejectTable['accounts'] = const SyncException(
            SyncErrorKind.rejected,
          );
        } else {
          server.failNext = SyncException(kind);
        }
        auth = FakeAuth(user: ada);
        start();

        final s = await until(bloc, (s) => s.phase == phase);
        // Nothing was lost: the change still waits in the outbox.
        expect(s.pending, 1);
        expect(s.lastSyncedAt, isNull);
      });
    }

    test('and recovers on the next run', () async {
      await accounts.save(account('a1'));
      server.failNext = const SyncException(SyncErrorKind.network);
      auth = FakeAuth(user: ada);
      start();
      await until(bloc, (s) => s.phase == SyncPhase.offline);

      bloc.add(const SyncRequested());
      final s = await until(
        bloc,
        (s) => s.phase == SyncPhase.idle && s.lastSyncedAt != null,
      );
      expect(s.user, ada);
    });
  });

  test('sign-out removes the local data and the session', () async {
    await accounts.save(account('a1'));
    auth = FakeAuth(user: ada);
    start();
    await until(bloc, (s) => s.lastSyncedAt != null);

    bloc.add(const SignOutRequested());
    final s = await until(bloc, (s) => s.phase == SyncPhase.signedOut);
    expect(s.user, isNull);
    await until(bloc, (s) => s.pending == 0);
    // Signing out awaits the engine, then the auth call, then the wipe.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(auth.signOutCalls, 1);
    expect(await accounts.getAccounts(), isEmpty);
    // Still on the server, for the next sign-in.
    expect(server.record('accounts', 'a1'), isNotNull);
  });

  group('sign-out with sync first', () {
    test('sends what is waiting, then signs out', () async {
      auth = FakeAuth(user: ada);
      start();
      await until(bloc, (s) => s.lastSyncedAt != null);
      // Offline when the change is made, so it is still waiting.
      server.failNext = const SyncException(SyncErrorKind.network);
      await accounts.save(account('a1'));
      await until(bloc, (s) => s.phase == SyncPhase.offline);

      bloc.add(const SignOutRequested(syncFirst: true));
      final s = await until(bloc, (s) => s.phase == SyncPhase.signedOut);
      expect(s.signingOut, isFalse);
      expect(server.record('accounts', 'a1'), isNotNull);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(auth.signOutCalls, 1);
      expect(await accounts.getAccounts(), isEmpty);
    });

    test('stays signed in when the changes cannot be sent', () async {
      server.failNext = const SyncException(SyncErrorKind.network);
      await accounts.save(account('a1'));
      auth = FakeAuth(user: ada);
      start();
      await until(bloc, (s) => s.phase == SyncPhase.offline);

      server.failNext = const SyncException(SyncErrorKind.network);
      bloc.add(const SignOutRequested(syncFirst: true));
      await until(bloc, (s) => s.signingOut);
      final s = await until(bloc, (s) => !s.signingOut);
      expect(s.user, ada);
      expect(s.phase, SyncPhase.offline);
      expect(s.pending, 1);
      expect(auth.signOutCalls, 0);
      expect(await accounts.getAccounts(), hasLength(1));
    });

    test(
      'stays signed in while a rejected change waits for its retry',
      () async {
        server.rejectTable['accounts'] = const SyncException(
          SyncErrorKind.rejected,
        );
        await accounts.save(account('a1'));
        auth = FakeAuth(user: ada);
        start();
        await until(bloc, (s) => s.phase == SyncPhase.rejected);
        server.rejectTable.clear();

        // The run succeeds, but the entry is not due yet (backoff).
        bloc.add(const SignOutRequested(syncFirst: true));
        await until(bloc, (s) => s.signingOut);
        final s = await until(bloc, (s) => !s.signingOut);
        expect(s.user, ada);
        expect(auth.signOutCalls, 0);
      },
    );
  });

  test("a different user never receives the previous user's data", () async {
    await accounts.save(account('a1'));
    auth = FakeAuth(user: ada);
    start();
    await until(bloc, (s) => s.lastSyncedAt != null);

    // Bob's account is empty. The session changes without a sign-out here,
    // as it can when another tab signs in.
    server.tables.clear();
    auth.emit(bob);
    final s = await until(bloc, (s) => s.user == bob && s.lastSyncedAt != null);
    expect(s.phase, SyncPhase.idle);
    expect(await accounts.getAccounts(), isEmpty);
    expect(server.record('accounts', 'a1'), isNull);
  });

  test('an expired session shows as signed out', () async {
    auth = FakeAuth(user: ada);
    start();
    await until(bloc, (s) => s.lastSyncedAt != null);
    auth.emit(null);
    final s = await until(bloc, (s) => s.phase == SyncPhase.signedOut);
    expect(s.user, isNull);
  });
}
