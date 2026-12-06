import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/config/app_config.dart';
import 'package:pocket_ledger/core/di/injection.dart';

void main() {
  group('AppConfig', () {
    test('is in demo mode without --dart-define values', () {
      // Tests run without SUPABASE_URL and SUPABASE_ANON_KEY.
      final config = AppConfig.fromEnvironment();
      expect(config.isDemoMode, isTrue);
      expect(config, const AppConfig());
    });

    test('needs both the URL and the key to leave demo mode', () {
      expect(
        const AppConfig(supabaseUrl: 'https://x.supabase.co').isDemoMode,
        isTrue,
      );
      expect(const AppConfig(supabaseAnonKey: 'key').isDemoMode, isTrue);
      expect(
        const AppConfig(
          supabaseUrl: 'https://x.supabase.co',
          supabaseAnonKey: 'key',
        ).isDemoMode,
        isFalse,
      );
    });
  });

  group('configureDependencies', () {
    tearDown(resetDependencies);

    test('registers the config', () async {
      const config = AppConfig(supabaseUrl: 'u', supabaseAnonKey: 'k');
      await configureDependencies(config: config);
      expect(getIt<AppConfig>(), config);
    });
  });
}
