import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_transform/stream_transform.dart';

import '../data/sync_engine.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import '../domain/sync_remote.dart';

sealed class SyncEvent extends Equatable {
  const SyncEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following the signed-in user and the outbox.
final class SyncStarted extends SyncEvent {
  const SyncStarted();
}

/// Sync now: from the button, the app coming back to the foreground, the
/// timer or new local changes. Ignored while a sync is running.
final class SyncRequested extends SyncEvent {
  const SyncRequested();
}

/// Signs out and removes the user's data from this device.
///
/// With [syncFirst], it first sends what is waiting and signs out only if
/// nothing is left; otherwise the user stays signed in and
/// [SyncStatus.signingOut] goes back to false.
final class SignOutRequested extends SyncEvent {
  const SignOutRequested({this.syncFirst = false});

  final bool syncFirst;

  @override
  List<Object?> get props => [syncFirst];
}

final class _UserChanged extends SyncEvent {
  const _UserChanged(this.user);

  final AuthUser? user;

  @override
  List<Object?> get props => [user];
}

final class _CountsChanged extends SyncEvent {
  const _CountsChanged({this.pending, this.conflicts});

  final int? pending;
  final int? conflicts;

  @override
  List<Object?> get props => [pending, conflicts];
}

/// Where sync stands.
enum SyncPhase {
  /// No one is signed in; data stays on this device.
  signedOut,

  /// Signed in; the last run finished (or none has run yet).
  idle,
  syncing,

  /// The last run could not reach the server. Changes wait in the outbox.
  offline,

  /// The server refused some changes; they are retried with backoff.
  rejected,

  /// The session is no longer valid; the user has to sign in again.
  signInAgain,
}

final class SyncStatus extends Equatable {
  const SyncStatus({
    this.phase = SyncPhase.signedOut,
    this.user,
    this.lastSyncedAt,
    this.pending = 0,
    this.conflicts = 0,
    this.signingOut = false,
  });

  final SyncPhase phase;
  final AuthUser? user;
  final DateTime? lastSyncedAt;

  /// Records waiting to be sent.
  final int pending;

  /// Local changes that lost to newer ones from other devices.
  final int conflicts;

  /// Sending the last changes before signing out.
  final bool signingOut;

  SyncStatus copyWith({
    SyncPhase? phase,
    AuthUser? Function()? user,
    DateTime? Function()? lastSyncedAt,
    int? pending,
    int? conflicts,
    bool? signingOut,
  }) => SyncStatus(
    phase: phase ?? this.phase,
    user: user == null ? this.user : user(),
    lastSyncedAt: lastSyncedAt == null ? this.lastSyncedAt : lastSyncedAt(),
    pending: pending ?? this.pending,
    conflicts: conflicts ?? this.conflicts,
    signingOut: signingOut ?? this.signingOut,
  );

  @override
  List<Object?> get props => [
    phase,
    user,
    lastSyncedAt,
    pending,
    conflicts,
    signingOut,
  ];
}

/// Decides when to sync and reports how it went.
///
/// It syncs after sign-in, when local changes are waiting (after a short
/// pause, so a burst of edits goes out together), every [interval], and
/// when asked ([SyncRequested], for example when the app returns to the
/// foreground). The engine retries failed records with backoff on its own;
/// this bloc only reports the outcome.
class SyncBloc extends Bloc<SyncEvent, SyncStatus> {
  SyncBloc({
    required this.auth,
    required this.engine,
    this.interval = const Duration(minutes: 5),
    this.changeDelay = const Duration(seconds: 2),
  }) : super(const SyncStatus()) {
    on<SyncStarted>(_onStarted);
    on<_UserChanged>(_onUserChanged, transformer: sequential());
    on<_CountsChanged>(
      (e, emit) =>
          emit(state.copyWith(pending: e.pending, conflicts: e.conflicts)),
    );
    on<SyncRequested>(_onRequested, transformer: droppable());
    on<SignOutRequested>(_onSignOut, transformer: droppable());
  }

  final AuthRepository auth;
  final SyncEngine engine;
  final Duration interval;
  final Duration changeDelay;

  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _timer;
  Future<Object?>? _running;

  void _onStarted(SyncStarted event, Emitter<SyncStatus> emit) {
    _subscriptions
      ..add(auth.watchUser().listen((u) => add(_UserChanged(u))))
      ..add(
        engine.watchPending().listen((n) => add(_CountsChanged(pending: n))),
      )
      ..add(
        engine.watchConflicts().listen(
          (n) => add(_CountsChanged(conflicts: n)),
        ),
      )
      // New local changes: sync once the user pauses.
      ..add(
        engine
            .watchPending()
            .where((n) => n > 0)
            .debounce(changeDelay)
            .listen((_) => add(const SyncRequested())),
      );
  }

  Future<void> _onUserChanged(
    _UserChanged event,
    Emitter<SyncStatus> emit,
  ) async {
    final user = event.user;
    if (user == null) {
      _timer?.cancel();
      emit(state.copyWith(phase: SyncPhase.signedOut, user: () => null));
      return;
    }
    if (user == state.user && state.phase != SyncPhase.signedOut) return;
    await engine.prepareFor(user.id);
    emit(
      state.copyWith(
        phase: SyncPhase.idle,
        user: () => user,
        lastSyncedAt: () => null,
      ),
    );
    final last = await engine.lastSyncedAt();
    emit(state.copyWith(lastSyncedAt: () => last));
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => add(const SyncRequested()));
    add(const SyncRequested());
  }

  Future<void> _onRequested(
    SyncRequested event,
    Emitter<SyncStatus> emit,
  ) async {
    if (state.user == null || state.signingOut) return;
    await _run(emit);
  }

  /// One engine run, reported in the state. Returns whether it finished
  /// without an error.
  Future<bool> _run(Emitter<SyncStatus> emit) async {
    emit(state.copyWith(phase: SyncPhase.syncing));
    final run = engine.sync();
    _running = run;
    final report = await run;
    final last = await engine.lastSyncedAt();
    emit(
      state.copyWith(
        phase: switch (report.error?.kind) {
          null => SyncPhase.idle,
          SyncErrorKind.network => SyncPhase.offline,
          SyncErrorKind.rejected => SyncPhase.rejected,
          SyncErrorKind.unauthorized => SyncPhase.signInAgain,
        },
        lastSyncedAt: () => last,
      ),
    );
    return report.ok;
  }

  Future<void> _onSignOut(
    SignOutRequested event,
    Emitter<SyncStatus> emit,
  ) async {
    if (event.syncFirst && state.user != null) {
      emit(state.copyWith(signingOut: true));
      await _running;
      final ok = await _run(emit);
      // Changes still waiting (for example one the server rejects) would
      // be lost: stay signed in.
      if (!ok || await engine.pendingCount() > 0) {
        emit(state.copyWith(signingOut: false));
        return;
      }
    }
    _timer?.cancel();
    // No new run may start, and a running one must finish before the data
    // is removed, or it could write records back afterwards.
    emit(const SyncStatus());
    await _running;
    await auth.signOut();
    await engine.clearLocalData();
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    for (final s in _subscriptions) {
      await s.cancel();
    }
    // A run keeps writing to the database; let it finish first.
    await _running;
    return super.close();
  }
}
