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
    await getIt<DemoSeeder>().seedIfEmpty();
  }
  runApp(PocketLedgerApp(config: config));
}
