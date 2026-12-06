import 'dart:ui';

/// Every colour the app uses, in one place. Widgets never use these
/// directly; they go through [ColorScheme] and [LedgerColors], which map
/// them to roles for light and dark mode.
abstract final class Palette {
  // Neutrals, cool grey.
  static const ink950 = Color(0xFF0D0F14);
  static const ink900 = Color(0xFF15181F);
  static const ink850 = Color(0xFF1C2029);
  static const ink800 = Color(0xFF252A35);
  static const ink700 = Color(0xFF353B48);
  static const ink500 = Color(0xFF5B6273);
  static const ink400 = Color(0xFF8A91A1);
  static const ink300 = Color(0xFFA9AFBC);
  static const ink200 = Color(0xFFD9DCE3);
  static const ink100 = Color(0xFFECEEF2);
  static const ink50 = Color(0xFFF5F6F8);
  static const white = Color(0xFFFFFFFF);

  // Brand: a deep blue that reads as calm and trustworthy.
  static const blue700 = Color(0xFF2448B8);
  static const blue600 = Color(0xFF2F57D6);
  static const blue300 = Color(0xFF93AEFF);
  static const blue100 = Color(0xFFE3E9FF);
  static const blue900 = Color(0xFF14245C);

  // Money in: green.
  static const green700 = Color(0xFF12704F);
  static const green300 = Color(0xFF5BD3A2);
  static const green100 = Color(0xFFDDF4EA);
  static const green900 = Color(0xFF0B3A2A);

  // Money out: red-orange, distinct from error red only by role.
  static const red700 = Color(0xFFB83A26);
  static const red300 = Color(0xFFFF9580);
  static const red100 = Color(0xFFFCE5E0);
  static const red900 = Color(0xFF4F1A10);

  // Budget warnings: amber.
  static const amber700 = Color(0xFF8A5A00);
  static const amber300 = Color(0xFFF2C14E);
  static const amber100 = Color(0xFFFBEFD2);
  static const amber900 = Color(0xFF3F2A00);

  /// Category colours for charts on light surfaces, in order. Hues stay
  /// apart for the common colour-vision deficiencies, and each reaches 3:1
  /// against the surface. Charts also label every segment, so colour is
  /// never the only signal.
  static const categoricalLight = <Color>[
    Color(0xFF2F57D6), // blue
    Color(0xFFC2690E), // orange
    Color(0xFF12866A), // teal
    Color(0xFFC2417E), // magenta
    Color(0xFF7A5AF0), // violet
    Color(0xFF6F7A12), // olive
    Color(0xFF1F7FB5), // sky
    Color(0xFFA0522D), // brown
  ];

  /// The same hues, lighter, for dark surfaces.
  static const categoricalDark = <Color>[
    Color(0xFF6F93FF),
    Color(0xFFF0A040),
    Color(0xFF35C495),
    Color(0xFFE57AAE),
    Color(0xFFA891FF),
    Color(0xFFB8C640),
    Color(0xFF5BBDF0),
    Color(0xFFD98C5F),
  ];
}
