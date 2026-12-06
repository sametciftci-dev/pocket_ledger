import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/money/currency.dart';
import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

export '../domain/app_settings.dart';

/// App-wide preferences. Each change shows at once and is saved in the
/// background; a failed save only means the change is not kept after a
/// restart.
class AppSettingsCubit extends Cubit<AppSettings> {
  AppSettingsCubit(this._repository, [super.initial = const AppSettings()]);

  final SettingsRepository _repository;

  Future<void> setMainCurrency(Currency currency) =>
      _update(state.copyWith(mainCurrency: currency));

  Future<void> setLanguage(AppLanguage language) =>
      _update(state.copyWith(language: language));

  Future<void> setTheme(ThemePreference theme) =>
      _update(state.copyWith(theme: theme));

  Future<void> setAppLock({required bool enabled}) =>
      _update(state.copyWith(appLock: enabled));

  Future<void> _update(AppSettings next) async {
    if (next == state) return;
    emit(next);
    await _repository.save(next);
  }
}
