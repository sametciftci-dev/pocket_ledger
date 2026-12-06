import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/features/settings/data/prefs_settings_repository.dart';
import 'package:pocket_ledger/features/settings/domain/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync prefs;
  late PrefsSettingsRepository repository;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
    repository = PrefsSettingsRepository(prefs);
  });

  test('starts with the defaults', () async {
    expect(await repository.load(), const AppSettings());
  });

  test('keeps what was saved', () async {
    const settings = AppSettings(
      mainCurrency: Currency.try_,
      language: AppLanguage.tr,
      theme: ThemePreference.dark,
      appLock: true,
    );
    await repository.save(settings);
    expect(await PrefsSettingsRepository(prefs).load(), settings);
  });

  test('falls back to the default for values it does not know', () async {
    await prefs.setString('settings.main_currency', 'XYZ');
    await prefs.setString('settings.language', 'klingon');
    await prefs.setString('settings.theme', 'sepia');
    await prefs.setString('settings.app_lock', 'yes');
    expect(await repository.load(), const AppSettings());
  });
}
