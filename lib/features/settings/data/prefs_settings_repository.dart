import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/money/currency.dart';
import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

/// Settings in the platform's preferences store (NSUserDefaults,
/// SharedPreferences, `localStorage` on the web). They are not secret; the
/// sync session is kept in secure storage instead.
class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const _currency = 'settings.main_currency';
  static const _language = 'settings.language';
  static const _theme = 'settings.theme';
  static const _appLock = 'settings.app_lock';

  @override
  Future<AppSettings> load() async {
    const defaults = AppSettings();
    final values = await _prefs.getAll(
      allowList: {_currency, _language, _theme, _appLock},
    );
    // A value this version does not know (written by a newer version, or
    // edited by hand) falls back to the default.
    T pick<T extends Enum>(List<T> all, String key, T fallback) =>
        all.where((e) => e.name == values[key]).firstOrNull ?? fallback;
    return AppSettings(
      mainCurrency:
          Currency.values
              .where((c) => c.code == values[_currency])
              .firstOrNull ??
          defaults.mainCurrency,
      language: pick(AppLanguage.values, _language, defaults.language),
      theme: pick(ThemePreference.values, _theme, defaults.theme),
      appLock: values[_appLock] == true,
    );
  }

  @override
  Future<void> save(AppSettings s) async {
    await _prefs.setString(_currency, s.mainCurrency.code);
    await _prefs.setString(_language, s.language.name);
    await _prefs.setString(_theme, s.theme.name);
    await _prefs.setBool(_appLock, s.appLock);
  }
}
