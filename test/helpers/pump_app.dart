import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/app.dart';
import 'package:pocket_ledger/core/config/app_config.dart';

import 'test_app.dart';

/// A config with a Supabase project, so demo mode is off.
const syncedConfig = AppConfig(
  supabaseUrl: 'https://example.supabase.co',
  supabasePublishableKey: 'test-publishable-key',
);

extension PumpApp on WidgetTester {
  /// Pumps the whole app at [size] with [locale], [textScale] and
  /// [brightness] (the platform setting that picks the light or dark theme).
  /// Without [app], it runs on an empty in-memory database. Returns the
  /// [TestApp], whose repositories can change data during the test.
  Future<TestApp> pumpLedgerApp({
    TestApp? app,
    AppConfig config = const AppConfig(),
    Size size = const Size(390, 844),
    Locale locale = const Locale('en'),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) async {
    view.physicalSize = size * view.devicePixelRatio;
    addTearDown(view.resetPhysicalSize);
    platformDispatcher.localeTestValue = locale;
    platformDispatcher.localesTestValue = [locale];
    addTearDown(platformDispatcher.clearLocaleTestValue);
    addTearDown(platformDispatcher.clearLocalesTestValue);
    platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(platformDispatcher.clearTextScaleFactorTestValue);
    platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(platformDispatcher.clearPlatformBrightnessTestValue);

    final testApp = app ?? TestApp();
    addTearDown(() => testApp.closeIn(this));
    await pumpWidget(
      PocketLedgerApp(
        config: config,
        blocs: testApp.blocs,
        // What the app would load from the device at start.
        settings: testApp.settings.saved,
      ),
    );
    await pumpAndSettle();
    return testApp;
  }

  /// Lets pending database work finish, then settles the frames.
  ///
  /// When a query is watched again (for example after a filter goes back
  /// to its first value), Drift can reuse a cached stream whose next value
  /// is scheduled outside the test's fake clock, so `pumpAndSettle` alone
  /// returns before the data arrives. One real event-loop turn delivers it.
  Future<void> settleData() async {
    await pumpAndSettle();
    await runAsync(() => Future<void>.delayed(Duration.zero));
    await pumpAndSettle();
  }
}
