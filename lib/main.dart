import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/demo/demo_seeder.dart';
import 'core/di/bloc_factory.dart';
import 'core/di/injection.dart';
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
    );
    supabase = Supabase.instance.client;
  }
  await configureDependencies(config: config, supabase: supabase);
  if (config.isDemoMode) {
    // The demo starts with six months of sample data, named in the
    // language the app will open in.
    final locale = basicLocaleListResolution(
      WidgetsBinding.instance.platformDispatcher.locales,
      supportedLocales,
    );
    final seeded = await getIt<DemoSeeder>().seedIfEmpty(
      names: DemoNames.of(lookupAppLocalizations(locale)),
    );
    debugPrint(seeded ? 'Demo data added' : 'Demo data already present');
  }
  runApp(PocketLedgerApp(config: config, blocs: getIt<BlocFactory>()));
}
