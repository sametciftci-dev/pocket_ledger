import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/core/design_system/design_system.dart';

void main() {
  testWidgets('shows title, message and action; hides the icon from '
      'screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: LedgerTheme.light,
        home: Scaffold(
          body: EmptyState(
            icon: Icons.inbox_outlined,
            title: 'Nothing here',
            message: 'Add something',
            action: FilledButton(
              onPressed: () => tapped = true,
              child: const Text('Add'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Add something'), findsOneWidget);
    await tester.tap(find.text('Add'));
    expect(tapped, isTrue);
    expect(
      find.descendant(
        of: find.byType(ExcludeSemantics),
        matching: find.byIcon(Icons.inbox_outlined),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
