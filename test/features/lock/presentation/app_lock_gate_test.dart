import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/features/lock/domain/device_auth.dart';
import 'package:pocket_ledger/features/settings/domain/app_settings.dart';

import '../../../helpers/fake_device_auth.dart';
import '../../../helpers/fake_settings.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/test_app.dart';

TestApp _locked(FakeDeviceAuth auth) => TestApp(
  settings: FakeSettings(const AppSettings(appLock: true)),
  deviceAuth: auth,
);

void _lifecycle(WidgetTester tester, List<AppLifecycleState> states) {
  for (final s in states) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
}

void main() {
  testWidgets('asks at start and hides the app until unlocked', (tester) async {
    final auth = FakeDeviceAuth()..hold = Completer();
    final semantics = tester.ensureSemantics();
    await tester.pumpLedgerApp(app: _locked(auth));

    expect(find.text('Pocket Ledger is locked'), findsOneWidget);
    expect(auth.reasons, ['Unlock Pocket Ledger']);
    // The overview is built but not visible to a screen reader.
    expect(find.bySemanticsLabel('Overview'), findsNothing);

    auth.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Pocket Ledger is locked'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Overview')), findsWidgets);
    semantics.dispose();
  });

  testWidgets('explains a failed attempt and lets the user try again', (
    tester,
  ) async {
    final auth = FakeDeviceAuth()
      ..results.addAll([UnlockResult.failed, UnlockResult.success]);
    await tester.pumpLedgerApp(app: _locked(auth));

    expect(find.text('Not recognized. Try again.'), findsOneWidget);
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.text('Pocket Ledger is locked'), findsNothing);
  });

  testWidgets('after a cancel, waits for the button', (tester) async {
    final auth = FakeDeviceAuth(next: UnlockResult.canceled);
    await tester.pumpLedgerApp(app: _locked(auth));
    expect(find.text('Pocket Ledger is locked'), findsOneWidget);
    expect(auth.reasons, hasLength(1));
  });

  testWidgets('says to wait after too many attempts', (tester) async {
    final auth = FakeDeviceAuth(next: UnlockResult.lockedOut);
    await tester.pumpLedgerApp(app: _locked(auth));
    expect(find.textContaining('Too many attempts.'), findsOneWidget);
  });

  testWidgets('turns the lock off if the device has no passcode any more', (
    tester,
  ) async {
    final app = _locked(FakeDeviceAuth(next: UnlockResult.unavailable));
    await tester.pumpLedgerApp(app: app);
    expect(find.text('Pocket Ledger is locked'), findsNothing);
    expect(app.settings.saved.appLock, isFalse);
  });

  testWidgets('covers the app while inactive and locks after 30 s away', (
    tester,
  ) async {
    final auth = FakeDeviceAuth();
    final app = _locked(auth);
    await tester.pumpLedgerApp(app: app);
    expect(find.text('Pocket Ledger is locked'), findsNothing);

    // App switcher: covered, not locked.
    _lifecycle(tester, [AppLifecycleState.inactive]);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    _lifecycle(tester, [AppLifecycleState.resumed]);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock_outline), findsNothing);

    // A minute in the background: locked, and asked again on return.
    auth.next = UnlockResult.canceled;
    _lifecycle(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden]);
    app.clock.advance(const Duration(minutes: 1));
    _lifecycle(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pumpAndSettle();
    expect(find.text('Pocket Ledger is locked'), findsOneWidget);
    expect(auth.reasons, hasLength(2));
  });

  testWidgets('without the lock the app opens directly', (tester) async {
    final app = TestApp();
    await tester.pumpLedgerApp(app: app);
    expect(find.text('Pocket Ledger is locked'), findsNothing);
    expect(app.deviceAuth.reasons, isEmpty);
  });
}
