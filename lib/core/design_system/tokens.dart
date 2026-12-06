/// Raw design tokens: spacing, radii, sizes and motion.
///
/// Widgets read colours and text styles from the theme
/// ([LedgerTheme], [LedgerColors]); these numbers are used directly.
library;

/// Spacing on a 4 dp grid.
abstract final class Space {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

/// Corner radii.
abstract final class Radii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 20;
  static const double pill = 999;
}

/// Fixed sizes.
abstract final class Sizes {
  /// Smallest touch target on any platform (Material and Apple HIG agree
  /// on 48 and 44; the larger one is used).
  static const double minTouchTarget = 48;
  static const double iconSm = 18;
  static const double icon = 24;
  static const double avatar = 40;

  /// Content is centred and capped at this width on wide screens.
  static const double maxContentWidth = 720;

  /// Above this width the app shows a navigation rail instead of a bottom
  /// bar.
  static const double railBreakpoint = 840;
}

/// Animation durations.
abstract final class Motion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
}
