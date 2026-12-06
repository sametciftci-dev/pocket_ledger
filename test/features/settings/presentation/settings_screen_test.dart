import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/features/lock/domain/device_auth.dart';
import 'package:pocket_ledger/features/settings/domain/app_settings.dart';

import '../../../helpers/fake_device_auth.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/test_app.dart';

Future<TestApp> _openSettings(WidgetTester tester, [TestApp? app]) async {
  final testApp = await tester.pumpLedgerApp(app: app);
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
  return testApp;
}

Future<void> _pick(WidgetTester tester, String row, String option) async {
  await tester.tap(find.text(row));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('switches the language at once and keeps it', (tester) async {
    final app = await _openSettings(tester);
    expect(find.text('Device language'), findsOneWidget);

    await _pick(tester, 'Language', 'Deutsch');
    expect(find.text('Einstellungen'), findsOneWidget);
    expect(find.text('Sprache'), findsOneWidget);
    expect(app.settings.saved.language, AppLanguage.de);

    await _pick(tester, 'Sprache', 'Sprache des Geräts');
    expect(find.text('Settings'), findsOneWidget);
    expect(app.settings.saved.language, AppLanguage.system);
  });

  testWidgets('switches to the dark theme', (tester) async {
    final app = await _openSettings(tester);
    expect(
      Theme.of(tester.element(find.text('Theme'))).brightness,
      Brightness.light,
    );
    await _pick(tester, 'Theme', 'Dark');
    expect(
      Theme.of(tester.element(find.text('Theme'))).brightness,
      Brightness.dark,
    );
    expect(app.settings.saved.theme, ThemePreference.dark);
  });

  testWidgets('picks the main currency by name', (tester) async {
    final app = await _openSettings(tester);
    expect(find.text('EUR · Euro'), findsOneWidget);
    await tester.tap(find.text('Main currency'));
    await tester.pumpAndSettle();
    expect(
      find.text('Totals across accounts are shown in this currency.'),
      findsOneWidget,
    );
    await tester.tap(find.text('GBP · British pound'));
    await tester.pumpAndSettle();
    expect(find.text('GBP · British pound'), findsOneWidget);
    expect(app.settings.saved.mainCurrency, Currency.gbp);
  });

  group('app lock', () {
    testWidgets('turns on after the user confirms', (tester) async {
      final app = await _openSettings(tester);
      await tester.tap(find.text('App lock'));
      await tester.pumpAndSettle();
      expect(app.deviceAuth.reasons, ['Confirm to turn on the app lock']);
      expect(app.settings.saved.appLock, isTrue);
      // Not locked right away: the user just authenticated.
      expect(find.text('Pocket Ledger is locked'), findsNothing);

      await tester.tap(find.text('App lock'));
      await tester.pumpAndSettle();
      expect(app.settings.saved.appLock, isFalse);
    });

    testWidgets('stays off when the user cancels', (tester) async {
      final app = await _openSettings(
        tester,
        TestApp(deviceAuth: FakeDeviceAuth(next: UnlockResult.canceled)),
      );
      await tester.tap(find.text('App lock'));
      await tester.pumpAndSettle();
      expect(app.settings.saved.appLock, isFalse);
    });

    testWidgets('explains a device without a passcode', (tester) async {
      await _openSettings(
        tester,
        TestApp(deviceAuth: FakeDeviceAuth(available: false)),
      );
      const message =
          'Set up a passcode or biometrics on this device to use the app lock.';
      expect(find.text(message), findsOneWidget);
      final tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
      expect(tile.onChanged, isNull);
    });

    testWidgets('says so when the passcode was removed meanwhile', (
      tester,
    ) async {
      final app = await _openSettings(
        tester,
        TestApp(deviceAuth: FakeDeviceAuth(next: UnlockResult.unavailable)),
      );
      await tester.tap(find.text('App lock'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Set up a passcode or biometrics on this device to use the app lock.',
        ),
        findsWidgets,
      );
      expect(app.settings.saved.appLock, isFalse);
    });
  });
}
