import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/core/design_system/design_system.dart';

void main() {
  group('LedgerTheme', () {
    test('light and dark carry their LedgerColors', () {
      expect(LedgerTheme.light.extension<LedgerColors>(), LedgerColors.light);
      expect(LedgerTheme.dark.extension<LedgerColors>(), LedgerColors.dark);
      expect(LedgerTheme.light.colorScheme.brightness, Brightness.light);
      expect(LedgerTheme.dark.colorScheme.brightness, Brightness.dark);
    });

    test('buttons are at least the minimum touch target', () {
      for (final theme in [LedgerTheme.light, LedgerTheme.dark]) {
        final size = theme.filledButtonTheme.style!.minimumSize!.resolve({});
        expect(size!.height, greaterThanOrEqualTo(Sizes.minTouchTarget));
        expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
      }
    });

    test('amount style uses tabular figures', () {
      const style = TextStyle(fontSize: 16);
      expect(style.tabular.fontFeatures, LedgerTypography.amountFeatures);
      expect(style.tabular.fontSize, 16);
    });
  });

  group('LedgerColors', () {
    test('lerp goes from one theme to the other', () {
      const a = LedgerColors.light;
      const b = LedgerColors.dark;
      expect(a.lerp(b, 0).income, a.income);
      expect(a.lerp(b, 1).income, b.income);
      expect(a.lerp(b, 1).categorical, b.categorical);
      expect(a.lerp(b, 0.25).categorical, a.categorical);
      expect(a.lerp(null, 0.5), same(a));
      final mid = a.lerp(b, 0.5);
      expect(mid.expense, Color.lerp(a.expense, b.expense, 0.5));
      expect(mid.warning, Color.lerp(a.warning, b.warning, 0.5));
      expect(mid.textMuted, Color.lerp(a.textMuted, b.textMuted, 0.5));
    });

    test('copyWith replaces only what is given', () {
      const red = Color(0xFFFF0000);
      final copy = LedgerColors.light.copyWith(income: red);
      expect(copy.income, red);
      expect(copy.expense, LedgerColors.light.expense);
      expect(LedgerColors.light.copyWith(), LedgerColors.light);
      final all = LedgerColors.light.copyWith(
        incomeContainer: red,
        expense: red,
        expenseContainer: red,
        warning: red,
        warningContainer: red,
        textMuted: red,
        categorical: const [red],
      );
      expect(all.warningContainer, red);
      expect(all.categorical, const [red]);
    });

    testWidgets('context.ledgerColors follows the theme', (tester) async {
      late LedgerColors seen;
      await tester.pumpWidget(
        MaterialApp(
          theme: LedgerTheme.dark,
          home: Builder(
            builder: (context) {
              seen = context.ledgerColors;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(seen, LedgerColors.dark);
    });
  });
}
