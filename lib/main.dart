import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/demo/demo_seeder.dart';
import 'core/di/bloc_factory.dart';
import 'core/di/injection.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  await configureDependencies(config: config);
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
