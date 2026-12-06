import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/demo/demo_seeder.dart';
import 'core/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  await configureDependencies(config: config);
  if (config.isDemoMode) {
    // The demo starts with six months of sample data.
    final seeded = await getIt<DemoSeeder>().seedIfEmpty();
    debugPrint(seeded ? 'Demo data added' : 'Demo data already present');
  }
  runApp(PocketLedgerApp(config: config));
}
