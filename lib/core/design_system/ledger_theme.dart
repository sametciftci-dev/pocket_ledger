import 'package:material_ui/material_ui.dart';

import 'ledger_colors.dart';
import 'palette.dart';
import 'tokens.dart';
import 'typography.dart';

/// Builds the light and dark [ThemeData] from the tokens.
///
/// The colour scheme is written out role by role instead of generated from
/// a seed, so every pair of foreground and background is a known value that
/// the contrast test can check.
abstract final class LedgerTheme {
  static final ColorScheme lightScheme = const ColorScheme(
    brightness: Brightness.light,
    primary: Palette.blue600,
    onPrimary: Palette.white,
    primaryContainer: Palette.blue100,
    onPrimaryContainer: Palette.blue900,
    secondary: Palette.ink700,
    onSecondary: Palette.white,
    secondaryContainer: Palette.ink100,
    onSecondaryContainer: Palette.ink900,
    tertiary: Palette.green700,
    onTertiary: Palette.white,
    error: Palette.red700,
    onError: Palette.white,
    errorContainer: Palette.red100,
    onErrorContainer: Palette.red900,
    surface: Palette.white,
    onSurface: Palette.ink900,
    onSurfaceVariant: Palette.ink500,
    surfaceContainerLowest: Palette.white,
    surfaceContainerLow: Palette.ink50,
    surfaceContainer: Palette.ink50,
    surfaceContainerHigh: Palette.ink100,
    surfaceContainerHighest: Palette.ink100,
    outline: Palette.ink400,
    outlineVariant: Palette.ink200,
    inverseSurface: Palette.ink900,
    onInverseSurface: Palette.ink50,
    inversePrimary: Palette.blue300,
    shadow: Palette.ink950,
    scrim: Palette.ink950,
  );

  static final ColorScheme darkScheme = const ColorScheme(
    brightness: Brightness.dark,
    primary: Palette.blue300,
    onPrimary: Palette.blue900,
    primaryContainer: Palette.blue700,
    onPrimaryContainer: Palette.blue100,
    secondary: Palette.ink200,
    onSecondary: Palette.ink900,
    secondaryContainer: Palette.ink800,
    onSecondaryContainer: Palette.ink100,
    tertiary: Palette.green300,
    onTertiary: Palette.green900,
    error: Palette.red300,
    onError: Palette.red900,
    errorContainer: Palette.red900,
    onErrorContainer: Palette.red100,
    surface: Palette.ink900,
    onSurface: Palette.ink100,
    onSurfaceVariant: Palette.ink300,
    surfaceContainerLowest: Palette.ink950,
    surfaceContainerLow: Palette.ink950,
    surfaceContainer: Palette.ink850,
    surfaceContainerHigh: Palette.ink800,
    surfaceContainerHighest: Palette.ink800,
    outline: Palette.ink400,
    outlineVariant: Palette.ink700,
    inverseSurface: Palette.ink100,
    onInverseSurface: Palette.ink900,
    inversePrimary: Palette.blue600,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  static ThemeData get light => _build(lightScheme, LedgerColors.light);
  static ThemeData get dark => _build(darkScheme, LedgerColors.dark);

  static ThemeData _build(ColorScheme scheme, LedgerColors ledger) {
    final text = LedgerTypography.textTheme(scheme.onSurface, ledger.textMuted);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.md),
    );
    const buttonSize = Size(64, Sizes.minTouchTarget);
    const buttonPadding = EdgeInsets.symmetric(horizontal: Space.xl);

    return ThemeData(
      fontFamily: LedgerTypography.fontFamily,
      colorScheme: scheme,
      textTheme: text,
      // The page background sits one step below cards.
      scaffoldBackgroundColor: scheme.surfaceContainerLow,
      extensions: [ledger],
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLow,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        selectedLabelTextStyle: text.labelMedium,
        unselectedLabelTextStyle: text.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
          side: BorderSide(color: scheme.outline),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(Sizes.minTouchTarget, Sizes.minTouchTarget),
          shape: shape,
          textStyle: text.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: text.labelMedium,
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: Space.md,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodySmall,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
        ),
      ),
    );
  }
}
