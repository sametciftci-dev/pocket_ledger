import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/app.dart';
import 'package:pocket_ledger/core/config/app_config.dart';

/// A config with a Supabase project, so demo mode is off.
const syncedConfig = AppConfig(
  supabaseUrl: 'https://example.supabase.co',
  supabaseAnonKey: 'test-anon-key',
);

extension PumpApp on WidgetTester {
  /// Pumps the whole app at [size] with [locale], [textScale] and
  /// [brightness] (the platform setting that picks the light or dark theme).
  Future<void> pumpLedgerApp({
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

    await pumpWidget(PocketLedgerApp(config: config));
    await pumpAndSettle();
  }
}
