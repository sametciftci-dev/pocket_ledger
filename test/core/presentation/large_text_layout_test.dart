import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/core/presentation/widgets.dart';

Future<void> _pump(WidgetTester tester, double scale, Widget child) =>
    tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Scaffold(body: child),
        ),
      ),
    );

void main() {
  test('stacks from 150% text', () {
    expect(AmountTile.stacks(TextScaler.noScaling), isFalse);
    expect(AmountTile.stacks(const TextScaler.linear(1.3)), isFalse);
    expect(AmountTile.stacks(const TextScaler.linear(1.5)), isTrue);
    expect(AmountTile.stacks(const TextScaler.linear(2)), isTrue);
  });

  group('AmountTile', () {
    const tile = AmountTile(
      title: Text('Total'),
      subtitle: Text('2 accounts'),
      amount: Text('€930.00'),
      trailingIcon: Icon(Icons.chevron_right),
    );

    testWidgets('puts the amount beside the title', (tester) async {
      await _pump(tester, 1, tile);
      final title = tester.getTopLeft(find.text('Total'));
      final amount = tester.getTopLeft(find.text('€930.00'));
      expect(amount.dx, greaterThan(title.dx));
      expect(
        tester.getCenter(find.byIcon(Icons.chevron_right)).dx,
        greaterThan(amount.dx),
      );
    });

    testWidgets('puts the amount under the subtitle at large text', (
      tester,
    ) async {
      await _pump(tester, 2, tile);
      expect(
        tester.getTopLeft(find.text('€930.00')).dy,
        greaterThan(tester.getTopLeft(find.text('2 accounts')).dy),
      );
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    });
  });

  group('SideBySide', () {
    const pair = SideBySide(start: Text('Food'), end: Text('€80 of €200'));

    testWidgets('one row normally', (tester) async {
      await _pump(tester, 1, pair);
      expect(
        tester.getTopLeft(find.text('Food')).dy,
        tester.getTopLeft(find.text('€80 of €200')).dy,
      );
    });

    testWidgets('one under the other at large text', (tester) async {
      await _pump(tester, 2, pair);
      expect(
        tester.getTopLeft(find.text('€80 of €200')).dy,
        greaterThan(tester.getTopLeft(find.text('Food')).dy),
      );
    });
  });
}
