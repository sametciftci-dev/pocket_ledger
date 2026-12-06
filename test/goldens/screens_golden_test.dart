@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/goldens.dart';
import '../helpers/pump_app.dart';
import '../helpers/sample_ledger.dart';
import '../helpers/test_app.dart';

/// The four tabs on the sample ledger, in light and dark, English and
/// German, on a 390 × 844 phone. The overview is also taken at 2x.
void main() {
  setUpAll(() async {
    await loadAppFonts();
    useTolerantGoldens();
  });

  const tabs = ['overview', 'transactions', 'budget', 'insights'];
  final variants = [
    for (final brightness in Brightness.values)
      for (final locale in const [Locale('en'), Locale('de')])
        (brightness, locale, 1.0),
    (Brightness.light, const Locale('en'), 2.0),
    (Brightness.dark, const Locale('de'), 2.0),
  ];

  for (final (index, tab) in tabs.indexed) {
    for (final (brightness, locale, ratio) in variants) {
      if (ratio != 1 && tab != 'overview') continue;
      final name =
          '${tab}_${brightness.name}_${locale.languageCode}_${ratio.toInt()}x';
      testWidgets(name, (tester) async {
        tester.view.devicePixelRatio = ratio;
        addTearDown(tester.view.resetDevicePixelRatio);
        final app = TestApp();
        await seedSample(app);
        await tester.pumpLedgerApp(
          app: app,
          size: const Size(390, 844),
          locale: locale,
          brightness: brightness,
        );
        await tester.tap(
          find
              .descendant(
                of: find.byType(NavigationBar),
                matching: find.byType(NavigationDestination),
              )
              .at(index),
        );
        await tester.settleData();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('images/$name.png'),
        );
      });
    }
  }
}
