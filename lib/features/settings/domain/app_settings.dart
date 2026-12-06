import 'package:equatable/equatable.dart';

import '../../../core/money/currency.dart';

/// The app's language: the device's, or one the user picked.
enum AppLanguage {
  system(null),
  en('en'),
  de('de'),
  tr('tr');

  const AppLanguage(this.code);

  /// The language code, or null to follow the device.
  final String? code;
}

/// Light, dark, or the device's setting.
enum ThemePreference { system, light, dark }

/// App-wide preferences, kept on the device between launches.
final class AppSettings extends Equatable {
  const AppSettings({
    this.mainCurrency = Currency.eur,
    this.language = AppLanguage.system,
    this.theme = ThemePreference.system,
    this.appLock = false,
  });

  /// Totals across accounts are shown in this currency.
  final Currency mainCurrency;
  final AppLanguage language;
  final ThemePreference theme;

  /// Ask for Face ID, fingerprint or the device passcode to open the app.
  final bool appLock;

  AppSettings copyWith({
    Currency? mainCurrency,
    AppLanguage? language,
    ThemePreference? theme,
    bool? appLock,
  }) => AppSettings(
    mainCurrency: mainCurrency ?? this.mainCurrency,
    language: language ?? this.language,
    theme: theme ?? this.theme,
    appLock: appLock ?? this.appLock,
  );

  @override
  List<Object?> get props => [mainCurrency, language, theme, appLock];
}
