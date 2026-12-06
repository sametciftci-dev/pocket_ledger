import 'package:material_ui/material_ui.dart';

/// The type scale. Sizes are in logical pixels before the user's text
/// scale is applied; nothing here clamps the scale, so Dynamic Type and
/// Android font size settings work everywhere.
abstract final class LedgerTypography {
  /// Inter (SIL OFL), bundled in `assets/fonts/inter/`.
  static const fontFamily = 'Inter';

  static TextTheme textTheme(Color onSurface, Color muted) {
    TextStyle style(
      double size,
      FontWeight weight,
      double height, {
      double spacing = 0,
      Color? color,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      height: height / size,
      letterSpacing: spacing,
      color: color ?? onSurface,
    );

    return TextTheme(
      displayLarge: style(40, FontWeight.w700, 48, spacing: -0.8),
      displayMedium: style(32, FontWeight.w700, 40, spacing: -0.6),
      displaySmall: style(28, FontWeight.w700, 36, spacing: -0.4),
      headlineLarge: style(26, FontWeight.w700, 32, spacing: -0.3),
      headlineMedium: style(22, FontWeight.w700, 28, spacing: -0.2),
      headlineSmall: style(20, FontWeight.w600, 26),
      titleLarge: style(18, FontWeight.w600, 24),
      titleMedium: style(16, FontWeight.w600, 22),
      titleSmall: style(14, FontWeight.w600, 20),
      bodyLarge: style(16, FontWeight.w400, 24),
      bodyMedium: style(14, FontWeight.w400, 20),
      bodySmall: style(13, FontWeight.w400, 18, color: muted),
      labelLarge: style(15, FontWeight.w600, 20),
      labelMedium: style(13, FontWeight.w600, 16, spacing: 0.1),
      labelSmall: style(12, FontWeight.w500, 16, spacing: 0.2, color: muted),
    );
  }

  /// Amounts use tabular figures, so digits line up in lists and do not
  /// jump while a number animates.
  static const List<FontFeature> amountFeatures = [
    FontFeature.tabularFigures(),
  ];
}

extension AmountStyle on TextStyle {
  /// This style with tabular figures, for money.
  TextStyle get tabular =>
      copyWith(fontFeatures: LedgerTypography.amountFeatures);
}
