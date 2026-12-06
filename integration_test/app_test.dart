import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/app.dart';
import 'package:pocket_ledger/core/config/app_config.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/database/connection.dart';
import 'package:pocket_ledger/core/demo/demo_seeder.dart';
import 'package:pocket_ledger/core/di/bloc_factory.dart';
import 'package:pocket_ledger/core/di/injection.dart';
import 'package:pocket_ledger/features/settings/domain/app_settings.dart';
import 'package:pocket_ledger/features/settings/domain/settings_repository.dart';
import 'package:pocket_ledger/features/transactions/presentation/transaction_editor_page.dart';
import 'package:pocket_ledger/l10n/app_localizations.dart';

/// The whole app on a real device or browser: the platform's SQLite (a file
/// on iOS and Android, WebAssembly with browser storage on the web), the
/// real shared preferences, demo data and the router. Only the exchange rate
/// server is replaced, so the test does not depend on the network.
///
///     flutter test integration_test -d <simulator or device>
///     flutter drive --driver=test_driver/integration_test.dart \
///       --target=integration_test/app_test.dart -d web-server  # with chromedriver
const _database = 'pocket_ledger_integration_test';
const _note = 'Integration test book';

http.Client _rates() => MockClient(
  (request) async => http.Response(
    jsonEncode({
      'base': 'EUR',
      'date': '2026-12-04',
      'rates': {
        'USD': 1.05,
        'GBP': 0.85,
        'CHF': 0.94,
        'TRY': 36.5,
        'PLN': 4.3,
        'SEK': 11.5,
        'JPY': 160.0,
      },
    }),
    200,
  ),
);

/// Starts the app as `main` does, on [_database]. With [fresh], the
/// database and the settings are emptied first, then demo data is added.
Future<void> _start(WidgetTester tester, {required bool fresh}) async {
  await configureDependencies(
    config: const AppConfig(),
    database: openConnection(_database),
    httpClient: _rates(),
  );
  final settingsStore = getIt<SettingsRepository>();
  if (fresh) {
    final db = getIt<AppDatabase>();
    await db.transaction(() async {
      for (final table in db.allTables) {
        await db.delete(table).go();
      }
    });
    // English whatever the device language is, so the finders match.
    await settingsStore.save(const AppSettings(language: AppLanguage.en));
    await getIt<DemoSeeder>().seedIfEmpty(
      names: DemoNames.of(lookupAppLocalizations(const Locale('en'))),
    );
  }
  await tester.pumpWidget(
    PocketLedgerApp(
      config: const AppConfig(),
      blocs: getIt<BlocFactory>(),
      settings: await settingsStore.load(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Closes the app and its database, as when it is quit.
Future<void> _quit(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
  await resetDependencies();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    if (getIt.isRegistered<SettingsRepository>()) {
      await getIt<SettingsRepository>().save(const AppSettings());
      await resetDependencies();
    }
  });

  testWidgets('adds a transaction and changes the language; both survive a '
      'restart', (tester) async {
    await _start(tester, fresh: true);
    expect(find.text('Overview'), findsWidgets);
    // Demo data is there.
    expect(find.text('Total balance'), findsOneWidget);

    // Add an expense.
    await tester.tap(find.text('Add transaction'));
    await tester.pumpAndSettle();
    final editor = find.byType(TransactionEditorPage);
    expect(editor, findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '12.34');
    await tester.tap(
      find.descendant(of: editor, matching: find.text('Groceries')),
    );
    await tester.enterText(find.byType(TextField).last, _note);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(find.text(_note), findsOneWidget);

    // Switch to German.
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();
    expect(find.text('Einstellungen'), findsOneWidget);

    // Quit and start again from what is stored on the device.
    await _quit(tester);
    await _start(tester, fresh: false);
    expect(find.text('Übersicht'), findsWidgets);
    await tester.tap(find.text('Buchungen'));
    await tester.pumpAndSettle();
    expect(find.text(_note), findsOneWidget);
  });
}
