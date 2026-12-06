import 'package:equatable/equatable.dart';

/// Build-time settings, passed with `--dart-define` (or
/// `--dart-define-from-file=.env`). Nothing secret is compiled in: the
/// Supabase publishable key is a public key, protected by row-level security.
class AppConfig extends Equatable {
  const AppConfig({this.supabaseUrl = '', this.supabasePublishableKey = ''});

  /// Reads the values given at build time.
  factory AppConfig.fromEnvironment() => const AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    supabasePublishableKey: String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  final String supabaseUrl;
  final String supabasePublishableKey;

  /// Without a Supabase project the app runs fully offline with sample
  /// data, and sync is off. The web demo runs this way.
  bool get isDemoMode => supabaseUrl.isEmpty || supabasePublishableKey.isEmpty;

  /// The local database. Demo mode and sync use separate databases, so
  /// sample data can never reach a sync account, even on a device or in a
  /// browser that ran the demo before. The demo keeps the original name,
  /// so existing demo data stays.
  String get databaseName =>
      isDemoMode ? 'pocket_ledger' : 'pocket_ledger_sync';

  @override
  List<Object?> get props => [supabaseUrl, supabasePublishableKey];
}
