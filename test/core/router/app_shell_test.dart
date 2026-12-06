import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/app.dart';
import 'package:pocket_ledger/core/design_system/design_system.dart';
import 'package:pocket_ledger/features/accounts/presentation/accounts_page.dart';
import 'package:pocket_ledger/features/overview/presentation/overview_page.dart';
import 'package:pocket_ledger/features/settings/presentation/settings_page.dart';
import 'package:pocket_ledger/l10n/app_localizations.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sample_ledger.dart';
import '../../helpers/test_app.dart';

/// Taps the tab labelled [label] in the bottom bar or rail.
Future<void> tapTab(WidgetTester tester, String label) async {
  final bar = find.byWidgetPredicate(
    (w) => w is NavigationBar || w is NavigationRail,
  );
  await tester.tap(find.descendant(of: bar, matching: find.text(label)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('starts on Overview with a bottom bar of four tabs', (
    tester,
  ) async {
    await tester.pumpLedgerApp();

    expect(find.byType(OverviewPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(find.text('Your month at a glance'), findsOneWidget);
  });

  testWidgets('switches tabs', (tester) async {
    await tester.pumpLedgerApp();

    await tapTab(tester, 'Transactions');
    expect(find.text('No transactions yet'), findsOneWidget);

    await tapTab(tester, 'Budget');
    expect(find.text('No budget for this month'), findsOneWidget);

    await tapTab(tester, 'Insights');
    expect(find.text('Nothing to chart yet'), findsOneWidget);

    // Tapping the current tab again stays there.
    await tapTab(tester, 'Insights');
    expect(find.text('Nothing to chart yet'), findsOneWidget);

    await tapTab(tester, 'Overview');
    expect(find.byType(OverviewPage), findsOneWidget);
  });

  testWidgets('opens Accounts and Settings above the tabs', (tester) async {
    await tester.pumpLedgerApp();

    await tester.tap(find.byTooltip('Accounts'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountsPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(OverviewPage), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('uses a navigation rail on wide screens', (tester) async {
    await tester.pumpLedgerApp(size: const Size(1200, 800));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tapTab(tester, 'Budget');
    expect(find.text('No budget for this month'), findsOneWidget);
  });

  group('demo mode banner', () {
    testWidgets('shows without a Supabase project', (tester) async {
      await tester.pumpLedgerApp();
      expect(find.byType(DemoModeBanner), findsOneWidget);
    });

    testWidgets('hides with a Supabase project', (tester) async {
      await tester.pumpLedgerApp(config: syncedConfig);
      expect(find.byType(DemoModeBanner), findsNothing);
    });
  });

  group('localization', () {
    testWidgets('German', (tester) async {
      await tester.pumpLedgerApp(locale: const Locale('de'));
      expect(find.text('Übersicht'), findsWidgets);
      expect(find.text('Buchungen'), findsOneWidget);
    });

    testWidgets('Turkish', (tester) async {
      await tester.pumpLedgerApp(locale: const Locale('tr'));
      expect(find.text('Özet'), findsWidgets);
      expect(find.text('İşlemler'), findsOneWidget);
    });

    test('every generated locale is offered, English first', () {
      expect(supportedLocales.first, const Locale('en'));
      expect(
        supportedLocales.toSet(),
        AppLocalizations.supportedLocales.toSet(),
      );
    });

    testWidgets('falls back to English for other locales', (tester) async {
      await tester.pumpLedgerApp(locale: const Locale('fr'));
      expect(find.text('Overview'), findsWidgets);
    });
  });

  group('accessibility', () {
    testWidgets('lays out at 200% text without overflow', (tester) async {
      for (final locale in const [Locale('en'), Locale('de'), Locale('tr')]) {
        await tester.pumpLedgerApp(
          locale: locale,
          textScale: 2,
          size: const Size(320, 640),
        );
        expect(tester.takeException(), isNull, reason: '$locale');
        await tester.tap(find.byType(NavigationDestination).at(1));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$locale');
      }
    });

    testWidgets('lays out every tab with data at 200% text', (tester) async {
      for (final locale in const [Locale('en'), Locale('de'), Locale('tr')]) {
        await tester.pumpWidget(const SizedBox());
        final app = TestApp();
        await seedSample(app);
        await tester.pumpLedgerApp(
          app: app,
          locale: locale,
          textScale: 2,
          size: const Size(320, 640),
        );
        await tester.settleData();
        final tabs = find.byType(NavigationDestination);
        for (var i = 0; i < tabs.evaluate().length; i++) {
          await tester.tap(tabs.at(i));
          await tester.settleData();
          expect(tester.takeException(), isNull, reason: '$locale tab $i');
        }
      }
    });

    testWidgets('meets tap target and labelling guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final brightness in Brightness.values) {
        await tester.pumpLedgerApp(brightness: brightness);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
      semantics.dispose();
    });

    testWidgets('dark platform setting picks the dark theme', (tester) async {
      await tester.pumpLedgerApp(brightness: Brightness.dark);
      final context = tester.element(find.byType(OverviewPage));
      expect(context.ledgerColors, LedgerColors.dark);
    });
  });
}
