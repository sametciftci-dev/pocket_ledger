import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/config/app_config.dart';

void main() {
  group('AppConfig', () {
    test('is in demo mode without --dart-define values', () {
      // Tests run without SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY.
      final config = AppConfig.fromEnvironment();
      expect(config.isDemoMode, isTrue);
      expect(config, const AppConfig());
    });

    test('needs both the URL and the key to leave demo mode', () {
      expect(
        const AppConfig(supabaseUrl: 'https://x.supabase.co').isDemoMode,
        isTrue,
      );
      expect(const AppConfig(supabasePublishableKey: 'key').isDemoMode, isTrue);
      expect(
        const AppConfig(
          supabaseUrl: 'https://x.supabase.co',
          supabasePublishableKey: 'key',
        ).isDemoMode,
        isFalse,
      );
    });
  });

  test('demo and sync never share a database', () {
    const demo = AppConfig();
    const synced = AppConfig(
      supabaseUrl: 'https://x.supabase.co',
      supabasePublishableKey: 'key',
    );
    expect(demo.databaseName, 'pocket_ledger');
    expect(synced.databaseName, isNot(demo.databaseName));
  });
}
