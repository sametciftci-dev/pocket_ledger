import 'package:equatable/equatable.dart';

/// Build-time settings, passed with `--dart-define` (or
/// `--dart-define-from-file=.env`). Nothing secret is compiled in: the
/// Supabase anon key is a public key, protected by row-level security.
class AppConfig extends Equatable {
  const AppConfig({this.supabaseUrl = '', this.supabaseAnonKey = ''});

  /// Reads the values given at build time.
  factory AppConfig.fromEnvironment() => const AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  final String supabaseUrl;
  final String supabaseAnonKey;

  /// Without a Supabase project the app runs fully offline with sample
  /// data, and sync is off. The web demo runs this way.
  bool get isDemoMode => supabaseUrl.isEmpty || supabaseAnonKey.isEmpty;

  @override
  List<Object?> get props => [supabaseUrl, supabaseAnonKey];
}
