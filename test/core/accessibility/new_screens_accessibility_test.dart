import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/core/config/app_config.dart';
import 'package:pocket_ledger/features/settings/domain/app_settings.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_device_auth.dart';
import '../../helpers/fake_settings.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/test_app.dart';

/// Settings, sign-in, the sign-out dialog and the lock screen, checked the
/// way the main tabs are in app_shell_test: tap targets, labels and
/// contrast in both themes, and layout at 200% text in every language.

const _locales = [Locale('en'), Locale('de'), Locale('tr')];
const _small = Size(320, 640);

Future<void> _guidelines(WidgetTester tester, String where) async {
  await expectLater(
    tester,
    meetsGuideline(androidTapTargetGuideline),
    reason: where,
  );
  await expectLater(
    tester,
    meetsGuideline(iOSTapTargetGuideline),
    reason: where,
  );
  await expectLater(
    tester,
    meetsGuideline(labeledTapTargetGuideline),
    reason: where,
  );
  await expectLater(
    tester,
    meetsGuideline(textContrastGuideline),
    reason: where,
  );
}

/// Signed in, with one change that cannot be sent, so the sign-out dialog
/// offers "Sync first".
Future<TestApp> _signedInWithPending() async {
  final app = TestApp(
    auth: FakeAuth(user: FakeAuth.userFor('ada@example.com')),
  );
  app.server.offline = true;
  await app.accounts.save(account('a1'));
  return app;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.settleData();
  }
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.settings_outlined).first);
  await _settle(tester);
}

/// Pumps a fresh app; re-pumping over an open page would keep its route.
Future<TestApp> _pump(
  WidgetTester tester, {
  TestApp? app,
  bool synced = false,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(390, 844),
  Brightness brightness = Brightness.light,
}) async {
  await tester.pumpWidget(const SizedBox());
  return tester.pumpLedgerApp(
    app: app,
    config: synced ? syncedConfig : const AppConfig(),
    locale: locale,
    textScale: textScale,
    size: size,
    brightness: brightness,
  );
}

Future<void> _show(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('settings', () {
    testWidgets('meets the guidelines, demo and signed in', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final brightness in Brightness.values) {
        await _pump(tester, brightness: brightness);
        await _openSettings(tester);
        await _guidelines(tester, 'demo $brightness');

        await _pump(
          tester,
          app: await _signedInWithPending(),
          synced: true,
          brightness: brightness,
        );
        await _openSettings(tester);
        await _guidelines(tester, 'signed in $brightness');

        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
        expect(find.text('Sync first'), findsOneWidget);
        await _guidelines(tester, 'sign-out dialog $brightness');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Main currency'));
        await tester.pumpAndSettle();
        await _guidelines(tester, 'currency picker $brightness');
        await tester.tapAt(Offset.zero);
        await tester.pumpAndSettle();
      }
      semantics.dispose();
    });

    testWidgets('lays out at 200% text in every language', (tester) async {
      for (final locale in _locales) {
        await _pump(
          tester,
          app: await _signedInWithPending(),
          synced: true,
          locale: locale,
          textScale: 2,
          size: _small,
        );
        await _openSettings(tester);
        expect(tester.takeException(), isNull, reason: '$locale settings');

        // Every row of the page, down to the sync buttons.
        await _show(tester, find.byType(TextButton).last);
        expect(tester.takeException(), isNull, reason: '$locale scrolled');

        await tester.tap(find.byType(TextButton).last);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$locale dialog');
        await tester.tapAt(Offset.zero);
        await tester.pumpAndSettle();

        await _show(tester, find.byIcon(Icons.payments_outlined));
        await tester.tap(find.byIcon(Icons.payments_outlined));
        await tester.pumpAndSettle();
        expect(find.byType(SimpleDialog), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$locale picker');
        await tester.tapAt(Offset.zero);
        await tester.pumpAndSettle();
      }
    });
  });

  group('sign-in', () {
    Future<void> openSignIn(
      WidgetTester tester, {
      Locale locale = const Locale('en'),
      double textScale = 1,
      Size size = const Size(390, 844),
      Brightness brightness = Brightness.light,
    }) async {
      await _pump(
        tester,
        app: TestApp(auth: FakeAuth()),
        synced: true,
        locale: locale,
        textScale: textScale,
        size: size,
        brightness: brightness,
      );
      await _openSettings(tester);
      final signIn = find.byType(FilledButton).last;
      await _show(tester, signIn);
      await tester.tap(signIn);
      await tester.pumpAndSettle();
    }

    testWidgets('meets the guidelines, with errors shown', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final brightness in Brightness.values) {
        await openSignIn(tester, brightness: brightness);
        await _guidelines(tester, 'sign-in $brightness');

        await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
        await tester.pumpAndSettle();
        expect(find.text('Enter a valid email address.'), findsOneWidget);
        await _guidelines(tester, 'sign-in errors $brightness');
      }
      semantics.dispose();
    });

    testWidgets('fields have labels a screen reader reads', (tester) async {
      final semantics = tester.ensureSemantics();
      await openSignIn(tester);
      expect(find.bySemanticsLabel('Email'), findsOneWidget);
      expect(find.bySemanticsLabel('Password'), findsOneWidget);
      expect(find.byTooltip('Show password'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('lays out at 200% text in every language', (tester) async {
      for (final locale in _locales) {
        await openSignIn(tester, locale: locale, textScale: 2, size: _small);
        expect(tester.takeException(), isNull, reason: '$locale');
      }
    });
  });

  group('lock screen', () {
    TestApp locked() => TestApp(
      settings: FakeSettings(const AppSettings(appLock: true)),
      deviceAuth: FakeDeviceAuth()..hold = Completer(),
    );

    testWidgets('meets the guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final brightness in Brightness.values) {
        await _pump(tester, app: locked(), brightness: brightness);
        expect(find.byIcon(Icons.fingerprint), findsOneWidget);
        await _guidelines(tester, 'lock $brightness');
      }
      semantics.dispose();
    });

    testWidgets('lays out at 200% text in every language', (tester) async {
      for (final locale in _locales) {
        await _pump(
          tester,
          app: locked(),
          locale: locale,
          textScale: 2,
          size: _small,
        );
        expect(tester.takeException(), isNull, reason: '$locale');
      }
    });
  });
}
