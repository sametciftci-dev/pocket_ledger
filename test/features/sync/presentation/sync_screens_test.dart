import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/features/settings/presentation/settings_page.dart';
import 'package:pocket_ledger/features/sync/domain/sync_remote.dart';
import 'package:pocket_ledger/features/sync/presentation/sign_in_page.dart';

import '../../../helpers/fake_auth.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/test_app.dart';

const _email = 'ada@example.com';

Future<TestApp> _openSettings(WidgetTester tester, TestApp app) async {
  await tester.pumpLedgerApp(app: app, config: syncedConfig);
  await tester.tap(find.byTooltip('Settings'));
  await tester.syncSettled();
  expect(find.byType(SettingsPage), findsOneWidget);
  return app;
}

extension on WidgetTester {
  /// Sync runs real database work; give it a few rounds to finish.
  Future<void> syncSettled() async {
    for (var i = 0; i < 4; i++) {
      await settleData();
    }
  }
}

void main() {
  testWidgets('in demo mode explains that sync needs a project', (
    tester,
  ) async {
    await tester.pumpLedgerApp();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('This demo keeps its data'), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);
  });

  testWidgets('signs in, syncs and shows the account', (tester) async {
    final app = TestApp(auth: FakeAuth(accounts: {_email: 'secret1'}));
    await app.accounts.save(account('a1'));
    await _openSettings(tester, app);
    expect(find.text('Sync is off'), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInPage), findsOneWidget);
    expect(
      find.text('Data already on this device is added to your account.'),
      findsOneWidget,
    );

    // Checked on submit, before anything is sent.
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Use at least 6 characters.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, _email);
    await tester.enterText(find.byType(TextField).last, 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.syncSettled();

    expect(find.byType(SignInPage), findsNothing);
    expect(find.text('Signed in as $_email'), findsOneWidget);
    expect(find.textContaining('Last synced Dec'), findsOneWidget);
    expect(find.text('No changes waiting'), findsOneWidget);
    expect(app.server.record('accounts', 'a1'), isNotNull);
  });

  testWidgets('says when the password is wrong', (tester) async {
    final app = TestApp(auth: FakeAuth(accounts: {_email: 'secret1'}));
    await _openSettings(tester, app);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, _email);
    await tester.enterText(find.byType(TextField).last, 'wrong-one');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Wrong email or password.'), findsOneWidget);
    expect(find.byType(SignInPage), findsOneWidget);
  });

  testWidgets('a new account that needs confirmation shows a notice', (
    tester,
  ) async {
    final app = TestApp(auth: FakeAuth()..confirmSignUp = true);
    await _openSettings(tester, app);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('No account yet? Create one'));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'bob@example.com');
    await tester.enterText(find.byType(TextField).last, 'secret2');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Check your inbox'), findsOneWidget);
    // Back to signing in, for after the link.
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
  });

  testWidgets('shows the password on request', (tester) async {
    final app = TestApp(auth: FakeAuth());
    await _openSettings(tester, app);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    TextField password() =>
        tester.widget<TextField>(find.byType(TextField).last);
    expect(password().obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(password().obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets('offline: keeps changes and warns before signing out', (
    tester,
  ) async {
    final auth = FakeAuth(user: FakeAuth.userFor(_email));
    final app = TestApp(auth: auth);
    app.server.offline = true;
    await app.accounts.save(account('a1'));
    await _openSettings(tester, app);

    expect(find.textContaining('Offline.'), findsOneWidget);
    expect(find.text('1 change waiting to be sent'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    expect(
      find.textContaining('1 change has not been sent yet and will be lost.'),
      findsOneWidget,
    );

    // Cancel keeps everything.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Signed in as $_email'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out anyway'));
    await tester.syncSettled();

    expect(find.text('Sync is off'), findsOneWidget);
    expect(auth.signOutCalls, 1);
    expect(await tester.runAsync(app.accounts.getAccounts), isEmpty);
  });

  testWidgets('"Sync first" sends the waiting changes, then signs out', (
    tester,
  ) async {
    final auth = FakeAuth(user: FakeAuth.userFor(_email));
    final app = TestApp(auth: auth);
    app.server.offline = true;
    await app.accounts.save(account('a1'));
    await _openSettings(tester, app);
    expect(find.text('1 change waiting to be sent'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    app.server.offline = false;
    await tester.tap(find.text('Sync first'));
    await tester.syncSettled();

    expect(find.text('Sync is off'), findsOneWidget);
    expect(app.server.record('accounts', 'a1'), isNotNull);
    expect(auth.signOutCalls, 1);
  });

  testWidgets('"Sync first" keeps the user signed in if sending fails', (
    tester,
  ) async {
    final auth = FakeAuth(user: FakeAuth.userFor(_email));
    final app = TestApp(auth: auth);
    app.server.offline = true;
    await app.accounts.save(account('a1'));
    await _openSettings(tester, app);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync first'));
    await tester.syncSettled();

    expect(
      find.text('Not all changes could be sent, so you are still signed in.'),
      findsOneWidget,
    );
    expect(find.text('Signed in as $_email'), findsOneWidget);
    expect(find.text('1 change waiting to be sent'), findsOneWidget);
    expect(auth.signOutCalls, 0);
  });

  testWidgets('without waiting changes, sign-out asks a plain question', (
    tester,
  ) async {
    final auth = FakeAuth(user: FakeAuth.userFor(_email));
    final app = TestApp(auth: auth);
    await _openSettings(tester, app);
    expect(find.text('No changes waiting'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sync first'), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'Sign out').last);
    await tester.syncSettled();
    expect(find.text('Sync is off'), findsOneWidget);
  });

  testWidgets('"Sync now" sends what is waiting', (tester) async {
    final app = TestApp(auth: FakeAuth(user: FakeAuth.userFor(_email)));
    app.server.failNext = const SyncException(SyncErrorKind.network);
    await app.accounts.save(account('a1'));
    await _openSettings(tester, app);
    expect(find.text('1 change waiting to be sent'), findsOneWidget);

    await tester.tap(find.text('Sync now'));
    await tester.syncSettled();
    expect(find.text('No changes waiting'), findsOneWidget);
    expect(find.textContaining('Last synced'), findsOneWidget);
  });
}
