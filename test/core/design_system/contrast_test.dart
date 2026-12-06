import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/core/design_system/design_system.dart';

/// WCAG 2.1 AA: 4.5:1 for text, 3:1 for large text and UI parts.
const text = 4.5;
const ui = 3.0;

void main() {
  test('contrastRatio matches known values', () {
    expect(
      contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      closeTo(21, 0.01),
    );
    expect(contrastRatio(const Color(0xFFFFFFFF), const Color(0xFFFFFFFF)), 1);
    // #767676 on white is the classic "just passes AA" grey.
    expect(
      contrastRatio(const Color(0xFF767676), const Color(0xFFFFFFFF)),
      closeTo(4.54, 0.01),
    );
  });

  for (final (name, scheme, ledger) in [
    ('light', LedgerTheme.lightScheme, LedgerColors.light),
    ('dark', LedgerTheme.darkScheme, LedgerColors.dark),
  ]) {
    group('$name theme meets WCAG AA', () {
      // Text appears on cards (surface) and on the page (container low).
      final backgrounds = {
        'surface': scheme.surface,
        'page': scheme.surfaceContainerLow,
        'container high': scheme.surfaceContainerHigh,
      };

      final textColors = {
        'onSurface': scheme.onSurface,
        'onSurfaceVariant': scheme.onSurfaceVariant,
        'textMuted': ledger.textMuted,
        'primary': scheme.primary,
        'income': ledger.income,
        'expense': ledger.expense,
        'warning': ledger.warning,
        'error': scheme.error,
      };

      for (final MapEntry(key: bgName, value: bg) in backgrounds.entries) {
        for (final MapEntry(key: fgName, value: fg) in textColors.entries) {
          test('$fgName on $bgName', () {
            expect(contrastRatio(fg, bg), greaterThanOrEqualTo(text));
          });
        }
      }

      final pairs = {
        'onPrimary on primary': (scheme.onPrimary, scheme.primary),
        'onPrimaryContainer on primaryContainer': (
          scheme.onPrimaryContainer,
          scheme.primaryContainer,
        ),
        'onSecondaryContainer on secondaryContainer': (
          scheme.onSecondaryContainer,
          scheme.secondaryContainer,
        ),
        'onError on error': (scheme.onError, scheme.error),
        'onErrorContainer on errorContainer': (
          scheme.onErrorContainer,
          scheme.errorContainer,
        ),
        'income on incomeContainer': (ledger.income, ledger.incomeContainer),
        'expense on expenseContainer': (
          ledger.expense,
          ledger.expenseContainer,
        ),
        'warning on warningContainer': (
          ledger.warning,
          ledger.warningContainer,
        ),
        'onInverseSurface on inverseSurface': (
          scheme.onInverseSurface,
          scheme.inverseSurface,
        ),
      };
      for (final MapEntry(key: label, value: (fg, bg)) in pairs.entries) {
        test(label, () {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(text));
        });
      }

      test('outline is visible as a control border', () {
        expect(
          contrastRatio(scheme.outline, scheme.surface),
          greaterThanOrEqualTo(ui),
        );
      });

      test('chart colours stand out from the surface', () {
        for (final c in ledger.categorical) {
          expect(
            contrastRatio(c, scheme.surface),
            greaterThanOrEqualTo(ui),
            reason: 'chart colour $c',
          );
        }
      });
    });
  }
}
