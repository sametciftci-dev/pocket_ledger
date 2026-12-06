import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/demo/demo_seeder.dart';
import 'core/di/bloc_factory.dart';
import 'core/di/injection.dart';
import 'features/settings/domain/settings_repository.dart';
import 'features/sync/data/secure_session_storage.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  SupabaseClient? supabase;
  if (!config.isDemoMode) {
    // Restores the session saved on this device, if there is one.
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
      // On iOS and Android the session goes to the Keychain or Keystore.
      // The web has no such store; Supabase keeps it in localStorage.
      authOptions: kIsWeb
          ? const FlutterAuthClientOptions()
          : FlutterAuthClientOptions(
              localStorage: SecureSessionStorage(
                key:
                    'sb-${Uri.parse(config.supabaseUrl).host.split('.').first}'
                    '-auth-token',
              ),
              pkceAsyncStorage: const SecurePkceStorage(),
            ),
    );
    supabase = Supabase.instance.client;
  }
  await configureDependencies(config: config, supabase: supabase);
  final settings = await getIt<SettingsRepository>().load();
  if (config.isDemoMode) {
    // The demo starts with six months of sample data, named in the
    // language the app will open in.
    final locale = switch (settings.language.code) {
      final code? => Locale(code),
      null => basicLocaleListResolution(
        WidgetsBinding.instance.platformDispatcher.locales,
        supportedLocales,
      ),
    };
    final seeded = await getIt<DemoSeeder>().seedIfEmpty(
      names: DemoNames.of(lookupAppLocalizations(locale)),
    );
    debugPrint(seeded ? 'Demo data added' : 'Demo data already present');
  }
  runApp(
    PocketLedgerApp(
      config: config,
      blocs: getIt<BlocFactory>(),
      settings: settings,
    ),
  );
}
