import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';

/// Finance-specific colour roles that [ColorScheme] has no slot for.
///
/// Read with `context.ledgerColors`.
@immutable
class LedgerColors extends ThemeExtension<LedgerColors> with Equatable {
  const LedgerColors({
    required this.income,
    required this.incomeContainer,
    required this.expense,
    required this.expenseContainer,
    required this.warning,
    required this.warningContainer,
    required this.textMuted,
    required this.categorical,
  });

  static const light = LedgerColors(
    income: Palette.green700,
    incomeContainer: Palette.green100,
    expense: Palette.red700,
    expenseContainer: Palette.red100,
    warning: Palette.amber700,
    warningContainer: Palette.amber100,
    textMuted: Palette.ink500,
    categorical: Palette.categoricalLight,
  );

  static const dark = LedgerColors(
    income: Palette.green300,
    incomeContainer: Palette.green900,
    expense: Palette.red300,
    expenseContainer: Palette.red900,
    warning: Palette.amber300,
    warningContainer: Palette.amber900,
    textMuted: Palette.ink300,
    categorical: Palette.categoricalDark,
  );

  /// Amounts coming in.
  final Color income;
  final Color incomeContainer;

  /// Amounts going out.
  final Color expense;
  final Color expenseContainer;

  /// A budget close to or over its limit.
  final Color warning;
  final Color warningContainer;

  /// Secondary text, still at least 4.5:1 on the surface.
  final Color textMuted;

  /// Chart colours, see [Palette.categoricalLight].
  final List<Color> categorical;

  @override
  List<Object?> get props => [
    income,
    incomeContainer,
    expense,
    expenseContainer,
    warning,
    warningContainer,
    textMuted,
    categorical,
  ];

  @override
  LedgerColors copyWith({
    Color? income,
    Color? incomeContainer,
    Color? expense,
    Color? expenseContainer,
    Color? warning,
    Color? warningContainer,
    Color? textMuted,
    List<Color>? categorical,
  }) => LedgerColors(
    income: income ?? this.income,
    incomeContainer: incomeContainer ?? this.incomeContainer,
    expense: expense ?? this.expense,
    expenseContainer: expenseContainer ?? this.expenseContainer,
    warning: warning ?? this.warning,
    warningContainer: warningContainer ?? this.warningContainer,
    textMuted: textMuted ?? this.textMuted,
    categorical: categorical ?? this.categorical,
  );

  @override
  LedgerColors lerp(LedgerColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return LedgerColors(
      income: mix(income, other.income),
      incomeContainer: mix(incomeContainer, other.incomeContainer),
      expense: mix(expense, other.expense),
      expenseContainer: mix(expenseContainer, other.expenseContainer),
      warning: mix(warning, other.warning),
      warningContainer: mix(warningContainer, other.warningContainer),
      textMuted: mix(textMuted, other.textMuted),
      categorical: t < 0.5 ? categorical : other.categorical,
    );
  }
}

extension LedgerColorsContext on BuildContext {
  /// The [LedgerColors] of the current theme.
  LedgerColors get ledgerColors => Theme.of(this).extension<LedgerColors>()!;
}
