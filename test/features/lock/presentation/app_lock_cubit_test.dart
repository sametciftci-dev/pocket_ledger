import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show AppLifecycleState;
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/features/lock/domain/device_auth.dart';
import 'package:pocket_ledger/features/lock/presentation/app_lock_cubit.dart';

import '../../../helpers/fake_device_auth.dart';

void main() {
  late FakeDeviceAuth auth;
  late FakeClock clock;

  setUp(() {
    auth = FakeDeviceAuth();
    clock = FakeClock();
  });

  AppLockCubit cubit({bool enabled = true}) {
    final c = AppLockCubit(auth: auth, clock: clock, enabled: enabled);
    addTearDown(c.close);
    return c;
  }

  Future<UnlockResult> unlock(AppLockCubit c) =>
      c.unlock(reason: 'Unlock', title: 'Locked', cancelLabel: 'Cancel');

  void away(AppLockCubit c, Duration duration) {
    c
      ..lifecycleChanged(AppLifecycleState.inactive)
      ..lifecycleChanged(AppLifecycleState.hidden)
      ..lifecycleChanged(AppLifecycleState.paused);
    clock.advance(duration);
    c
      ..lifecycleChanged(AppLifecycleState.hidden)
      ..lifecycleChanged(AppLifecycleState.inactive)
      ..lifecycleChanged(AppLifecycleState.resumed);
  }

  test('starts locked only when the lock is on', () {
    expect(cubit().state.locked, isTrue);
    expect(cubit(enabled: false).state.locked, isFalse);
  });

  test('unlocks after a successful prompt', () async {
    final c = cubit();
    expect(await unlock(c), UnlockResult.success);
    expect(c.state.locked, isFalse);
    expect(c.state.lastResult, UnlockResult.success);
    expect(auth.reasons, ['Unlock']);
  });

  test('stays locked after a failed or cancelled prompt', () async {
    final c = cubit();
    auth.results.addAll([UnlockResult.failed, UnlockResult.canceled]);
    await unlock(c);
    expect(c.state.locked, isTrue);
    expect(c.state.lastResult, UnlockResult.failed);
    await unlock(c);
    expect(c.state.lastResult, UnlockResult.canceled);
    expect(c.state.locked, isTrue);
  });

  test('opens when the device has no passcode any more', () async {
    final c = cubit();
    auth.next = UnlockResult.unavailable;
    await unlock(c);
    expect(c.state.locked, isFalse);
    expect(c.state.lastResult, UnlockResult.unavailable);
  });

  test('a short trip to another app does not lock', () async {
    final c = cubit();
    await unlock(c);
    away(c, const Duration(seconds: 29));
    expect(c.state.locked, isFalse);
    expect(c.state.obscured, isFalse);
  });

  test('locks after 30 seconds in the background', () async {
    final c = cubit();
    await unlock(c);
    away(c, const Duration(seconds: 30));
    expect(c.state.locked, isTrue);
  });

  test('hides the content while inactive', () async {
    final c = cubit();
    await unlock(c);
    c.lifecycleChanged(AppLifecycleState.inactive);
    expect(c.state.obscured, isTrue);
    c.lifecycleChanged(AppLifecycleState.resumed);
    expect(c.state.obscured, isFalse);
    expect(c.state.locked, isFalse);
  });

  test('ignores the lifecycle while the prompt shows', () async {
    final c = cubit();
    auth.hold = Completer();
    final pending = unlock(c);
    // Face ID makes the app inactive for a moment.
    c.lifecycleChanged(AppLifecycleState.inactive);
    expect(c.state.obscured, isFalse);
    // A second prompt is not started.
    expect(await unlock(c), UnlockResult.canceled);
    auth.hold!.complete();
    await pending;
    expect(c.state.locked, isFalse);
    expect(auth.reasons, hasLength(1));
  });

  test('does nothing while the lock is off', () {
    final c = cubit(enabled: false);
    away(c, const Duration(hours: 1));
    c.lifecycleChanged(AppLifecycleState.inactive);
    expect(c.state, const AppLockState());
  });

  test('turning it on does not lock now; turning it off unlocks', () {
    final c = cubit(enabled: false)..setEnabled(enabled: true);
    expect(c.state.enabled, isTrue);
    expect(c.state.locked, isFalse);

    final locked = cubit()..setEnabled(enabled: false);
    expect(locked.state.locked, isFalse);
    expect(locked.state.enabled, isFalse);
  });
}
