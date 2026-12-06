import 'package:get_it/get_it.dart';

import '../config/app_config.dart';

/// The service locator. Only the composition root (this file, `main` and
/// tests) reads it; widgets get their blocs through `BlocProvider` and
/// blocs get repositories through their constructors.
final GetIt getIt = GetIt.instance;

/// Registers every dependency by hand. Each stage of the project adds its
/// part here, so the whole object graph can be read in one place.
///
/// Tests call [resetDependencies] and then this with fakes.
Future<void> configureDependencies({required AppConfig config}) async {
  getIt.registerSingleton<AppConfig>(config);
}

/// Removes every registration, for tests.
Future<void> resetDependencies() => getIt.reset();
