import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/features/accounts/presentation/accounts_page.dart';
import 'package:pocket_ledger/features/transactions/presentation/transaction_editor_page.dart';

import '../../core/router/app_shell_test.dart' show tapTab;
import '../../helpers/pump_app.dart';
import '../../helpers/sample_ledger.dart';
import '../../helpers/test_app.dart';

/// The app on the sample ledger.
Future<TestApp> pumpSample(WidgetTester tester, {Size? size}) async {
  final app = TestApp();
  await seedSample(app);
  await tester.pumpLedgerApp(app: app, size: size ?? const Size(390, 1400));
  return app;
}

void main() {
  group('Overview', () {
    testWidgets('shows the month, balance, budget and recent items', (
      tester,
    ) async {
      await pumpSample(tester);
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('≈ €910.00'), findsOneWidget);
      expect(find.text('+€1,000.00'), findsWidgets);
      expect(find.text('≈ −€90.00'), findsOneWidget);
      expect(find.text('≈ €930.00'), findsOneWidget);
      expect(find.text('2 accounts'), findsOneWidget);
      expect(find.text('€80.00 of €200.00'), findsWidgets);
      expect(find.text('Cinema'), findsOneWidget);
      expect(
        find.text('Converted at ECB reference rates of Dec 4, 2026.'),
        findsOneWidget,
      );
    });

    testWidgets('reads converted totals as approximate', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpSample(tester);
      expect(
        find.bySemanticsLabel(RegExp(r'approx\. €930\.00')),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('without data invites to add an account', (tester) async {
      await tester.pumpLedgerApp();
      await tester.tap(find.text('Add account'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountsPage), findsOneWidget);
    });

    testWidgets('links to the budget and the list', (tester) async {
      await pumpSample(tester);
      await tester.tap(find.text('See all').first);
      await tester.pumpAndSettle();
      expect(find.text('Total budget'), findsOneWidget);
    });
  });

  group('Transaction editor', () {
    testWidgets('adds an expense and returns with the totals updated', (
      tester,
    ) async {
      final app = await pumpSample(tester);
      await tester.tap(find.text('Add transaction'));
      await tester.pumpAndSettle();
      expect(find.byType(TransactionEditorPage), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, '9,99');
      await tester.tap(find.text('Fun'));
      await tester.enterText(find.byType(TextField).last, 'Book');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(TransactionEditorPage), findsNothing);
      expect(find.text('Transaction saved'), findsOneWidget);
      expect(find.text('Book'), findsOneWidget);
      expect(find.text('≈ −€99.99'), findsOneWidget);
      // A one-off query: a watch stream's `first` never completes in the
      // fake-async zone of a widget test.
      final saved = await (app.db.select(
        app.db.transactions,
      )..where((t) => t.note.equals('Book'))).getSingle();
      expect(saved.amountMinor, 999);
      expect(saved.accountId, 'eur');
    });

    testWidgets('shows what is missing after Save', (tester) async {
      await pumpSample(tester);
      await tester.tap(find.text('Add transaction'));
      await tester.pumpAndSettle();
      expect(find.text('Enter an amount above zero.'), findsNothing);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter an amount above zero.'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, '5');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a category.'), findsOneWidget);
    });

    testWidgets('edits and deletes an existing one', (tester) async {
      await pumpSample(tester);
      await tester.tap(find.text('Market'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsOneWidget);
      expect(find.text('50.00'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Transaction deleted'), findsOneWidget);
      expect(find.text('Market'), findsNothing);
    });
  });

  group('Transactions', () {
    testWidgets('groups by day and filters', (tester) async {
      await pumpSample(tester);
      await tapTab(tester, 'Transactions');
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('Thu, Dec 3'), findsOneWidget);

      await tester.tap(find.text('Income'));
      await tester.pumpAndSettle();
      expect(find.text('Market'), findsNothing);
      expect(find.text('Pay'), findsOneWidget);

      await tester.tap(find.text('All').first);
      await tester.settleData();
      await tester.enterText(find.byType(SearchBar), 'cine');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.settleData();
      expect(find.text('Cinema'), findsOneWidget);
      expect(find.text('Market'), findsNothing);

      await tester.enterText(find.byType(SearchBar), 'zzz');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.settleData();
      expect(find.text('No matches'), findsOneWidget);
    });

    testWidgets('filters by account', (tester) async {
      await pumpSample(tester);
      await tapTab(tester, 'Transactions');
      // On a phone the chip is fully on screen without scrolling.
      final chip = tester.getRect(
        find.ancestor(
          of: find.text('All accounts'),
          matching: find.byType(FilterChip),
        ),
      );
      expect(chip.right, lessThanOrEqualTo(390 - 16));
      await tester.tap(find.text('All accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Travel').last);
      await tester.pumpAndSettle();
      expect(find.text('Cinema'), findsOneWidget);
      expect(find.text('Market'), findsNothing);
    });

    testWidgets('swipe to delete asks first', (tester) async {
      await pumpSample(tester);
      await tapTab(tester, 'Transactions');
      await tester.drag(find.text('Market'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Delete this transaction?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Market'), findsOneWidget);

      await tester.drag(find.text('Market'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Market'), findsNothing);
    });

    testWidgets('moves between months, not past this one', (tester) async {
      await pumpSample(tester);
      await tapTab(tester, 'Transactions');
      final next = find.ancestor(
        of: find.byTooltip('Next month'),
        matching: find.byType(IconButton),
      );
      expect(tester.widget<IconButton>(next).onPressed, isNull);
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Fri, Nov 20'), findsOneWidget);
    });
  });

  group('Accounts', () {
    testWidgets('adds an account', (tester) async {
      await pumpSample(tester);
      await tester.tap(find.byTooltip('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add account'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name.'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Cash');
      await tester.enterText(
        find.widgetWithText(TextField, 'Opening balance'),
        '-20',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Cash'), findsWidgets);
      expect(find.text('−€20.00'), findsOneWidget);
    });

    testWidgets('archives and deletes an account', (tester) async {
      await pumpSample(tester);
      await tester.tap(find.byTooltip('Accounts'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archive'));
      await tester.pumpAndSettle();
      expect(find.text('Card · USD · Archived'), findsOneWidget);

      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Travel?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Delete').last);
      await tester.pumpAndSettle();
      expect(find.text('Travel'), findsNothing);
    });

    testWidgets('explains a locked currency', (tester) async {
      await pumpSample(tester);
      await tester.tap(find.byTooltip('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Card').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('EUR').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('USD').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'The currency cannot change once the account has transactions.',
        ),
        findsOneWidget,
      );
    });
  });

  group('Budget', () {
    testWidgets('sets a limit and copies last month', (tester) async {
      await pumpSample(tester);
      await tapTab(tester, 'Budget');
      expect(find.text('€120.00 left'), findsWidgets);

      await tester.tap(find.text('Fun'));
      await tester.pumpAndSettle();
      expect(find.text('Limit for Fun'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '5');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Over the limit'), findsOneWidget);

      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      expect(find.text('January 2027'), findsOneWidget);
      await tester.tap(find.text('Copy last month'));
      await tester.pumpAndSettle();
      expect(find.text('2 limits copied'), findsOneWidget);
    });

    testWidgets('removes a limit', (tester) async {
      await pumpSample(tester);
      await tapTab(tester, 'Budget');
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove limit'));
      await tester.pumpAndSettle();
      expect(find.text('No budget for this month'), findsOneWidget);
    });

    testWidgets('manages categories', (tester) async {
      await pumpSample(tester);
      await tapTab(tester, 'Budget');
      await tester.tap(find.byTooltip('Categories'));
      await tester.pumpAndSettle();
      expect(find.text('Pay'), findsOneWidget);

      await tester.tap(find.text('Add category'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Pets');
      await tester.tap(find.byTooltip('Pets'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Pets'), findsOneWidget);

      await tester.tap(find.text('Pets'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete').last);
      await tester.pumpAndSettle();
      expect(find.text('Pets'), findsNothing);
    });
  });

  group('Insights', () {
    testWidgets('describes each chart to screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpSample(tester);
      await tapTab(tester, 'Insights');
      expect(
        find.bySemanticsLabel(
          RegExp(
            r'Spending by category\. Largest: Food, €80\.00, 89 percent\.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('December 2026: income €1,000.00')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp(r'Highest spending: €50\.00 on Thu, Dec 3\.'),
        ),
        findsOneWidget,
      );
      expect(find.text('89%'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('is empty without data', (tester) async {
      await tester.pumpLedgerApp();
      await tapTab(tester, 'Insights');
      expect(find.text('Nothing to chart yet'), findsOneWidget);
    });
  });
}
