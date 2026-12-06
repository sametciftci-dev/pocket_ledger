import 'app_settings.dart';

/// Stores [AppSettings] on this device. Settings are not synced and are
/// kept when the user signs out.
abstract interface class SettingsRepository {
  /// The saved settings, with defaults for anything not saved yet.
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}
