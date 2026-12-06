import 'package:pocket_ledger/features/settings/domain/app_settings.dart';
import 'package:pocket_ledger/features/settings/domain/settings_repository.dart';

/// Settings in memory; [saved] is what the app last stored.
class FakeSettings implements SettingsRepository {
  FakeSettings([this.saved = const AppSettings()]);

  AppSettings saved;
  var saves = 0;

  @override
  Future<AppSettings> load() async => saved;

  @override
  Future<void> save(AppSettings settings) async {
    saves++;
    saved = settings;
  }
}
