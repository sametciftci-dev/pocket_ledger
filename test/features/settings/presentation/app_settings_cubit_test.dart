import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/features/settings/presentation/app_settings_cubit.dart';

import '../../../helpers/fake_settings.dart';

void main() {
  late FakeSettings store;

  setUp(() => store = FakeSettings());

  blocTest<AppSettingsCubit, AppSettings>(
    'shows each change at once and saves it',
    build: () => AppSettingsCubit(store),
    act: (c) async {
      await c.setMainCurrency(Currency.gbp);
      await c.setLanguage(AppLanguage.de);
      await c.setTheme(ThemePreference.dark);
      await c.setAppLock(enabled: true);
    },
    expect: () => const [
      AppSettings(mainCurrency: Currency.gbp),
      AppSettings(mainCurrency: Currency.gbp, language: AppLanguage.de),
      AppSettings(
        mainCurrency: Currency.gbp,
        language: AppLanguage.de,
        theme: ThemePreference.dark,
      ),
      AppSettings(
        mainCurrency: Currency.gbp,
        language: AppLanguage.de,
        theme: ThemePreference.dark,
        appLock: true,
      ),
    ],
    verify: (c) {
      expect(store.saved, c.state);
      expect(store.saves, 4);
    },
  );

  blocTest<AppSettingsCubit, AppSettings>(
    'does not save a value that did not change',
    build: () => AppSettingsCubit(store),
    act: (c) => c.setTheme(ThemePreference.system),
    expect: () => <AppSettings>[],
    verify: (_) => expect(store.saves, 0),
  );
}
