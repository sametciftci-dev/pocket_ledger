import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' show AppLifecycleState;

import '../../../core/time/clock.dart';
import '../domain/device_auth.dart';

final class AppLockState extends Equatable {
  const AppLockState({
    this.enabled = false,
    this.locked = false,
    this.obscured = false,
    this.unlocking = false,
    this.lastResult,
  });

  final bool enabled;

  /// The lock screen covers the app until the user authenticates.
  final bool locked;

  /// The app is inactive (for example in the app switcher): its content is
  /// hidden so the snapshot shows no amounts.
  final bool obscured;

  /// The system prompt is showing.
  final bool unlocking;

  /// How the last attempt ended, to explain a failure on the lock screen.
  final UnlockResult? lastResult;

  AppLockState copyWith({
    bool? enabled,
    bool? locked,
    bool? obscured,
    bool? unlocking,
    UnlockResult? Function()? lastResult,
  }) => AppLockState(
    enabled: enabled ?? this.enabled,
    locked: locked ?? this.locked,
    obscured: obscured ?? this.obscured,
    unlocking: unlocking ?? this.unlocking,
    lastResult: lastResult == null ? this.lastResult : lastResult(),
  );

  @override
  List<Object?> get props => [enabled, locked, obscured, unlocking, lastResult];
}

/// Decides when the app is locked.
///
/// With the lock on, the app starts locked and locks again after it was
/// in the background for [grace] or longer; a quick switch to another app
/// and back does not ask again. While the app is inactive its content is
/// hidden. The system prompt itself makes the app inactive for a moment,
/// so lifecycle changes are ignored while it shows.
class AppLockCubit extends Cubit<AppLockState> {
  AppLockCubit({
    required this.auth,
    required this.clock,
    required bool enabled,
    this.grace = const Duration(seconds: 30),
  }) : super(AppLockState(enabled: enabled, locked: enabled));

  final DeviceAuth auth;
  final Clock clock;
  final Duration grace;

  DateTime? _leftAt;

  /// The setting changed. Turning the lock on does not lock the app now:
  /// the user just authenticated to turn it on.
  void setEnabled({required bool enabled}) => emit(
    state.copyWith(
      enabled: enabled,
      locked: enabled && state.locked,
      obscured: false,
      lastResult: () => null,
    ),
  );

  void lifecycleChanged(AppLifecycleState lifecycle) {
    if (!state.enabled || state.unlocking) return;
    switch (lifecycle) {
      case AppLifecycleState.inactive:
        emit(state.copyWith(obscured: true));
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _leftAt ??= clock.now();
        emit(state.copyWith(obscured: true));
      case AppLifecycleState.resumed:
        final leftAt = _leftAt;
        _leftAt = null;
        final away = leftAt == null
            ? Duration.zero
            : clock.now().difference(leftAt);
        emit(
          state.copyWith(
            obscured: false,
            locked: state.locked || away >= grace,
          ),
        );
      case AppLifecycleState.detached:
        break;
    }
  }

  /// Shows the system prompt. Returns how it ended.
  Future<UnlockResult> unlock({
    required String reason,
    required String title,
    required String cancelLabel,
  }) async {
    if (state.unlocking) return UnlockResult.canceled;
    emit(state.copyWith(unlocking: true, lastResult: () => null));
    final result = await auth.authenticate(
      reason: reason,
      title: title,
      cancelLabel: cancelLabel,
    );
    emit(
      state.copyWith(
        unlocking: false,
        obscured: false,
        // Without a passcode on the device the lock cannot work; it is
        // turned off rather than locking the user out of their data.
        locked: switch (result) {
          UnlockResult.success || UnlockResult.unavailable => false,
          _ => state.locked,
        },
        lastResult: () => result,
      ),
    );
    return result;
  }
}
