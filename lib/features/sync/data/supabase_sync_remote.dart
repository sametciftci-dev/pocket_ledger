import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/sync_remote.dart';

/// [SyncRemote] on the Supabase tables of `supabase/migrations/`, through
/// PostgREST. Row-level security limits every request to the signed-in
/// user's rows, and the server sets `user_id` and `seq` itself.
class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote(
    this._client, {
    this.timeout = const Duration(seconds: 20),
  });

  final SupabaseClient _client;
  final Duration timeout;

  @override
  Future<void> push(String table, List<Map<String, Object?>> records) => _guard(
    () => _client
        .from(table)
        .upsert(records, onConflict: 'id', defaultToNull: false),
  );

  @override
  Future<List<Map<String, Object?>>> pull(
    String table, {
    required int afterSeq,
    required int limit,
  }) => _guard(
    () => _client
        .from(table)
        .select()
        .gt('seq', afterSeq)
        .order('seq', ascending: true)
        .limit(limit),
  );

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request().timeout(timeout);
    } on PostgrestException catch (e) {
      throw SyncException(_kindOf(e), '${e.code}: ${e.message}');
    } on AuthException catch (e) {
      throw SyncException(SyncErrorKind.unauthorized, e.message);
    } on TimeoutException {
      throw const SyncException(SyncErrorKind.network, 'timeout');
    } on http.ClientException catch (e) {
      throw SyncException(SyncErrorKind.network, e.message);
    }
  }

  static SyncErrorKind _kindOf(PostgrestException e) {
    final code = e.code ?? '';
    // PGRST301/302: missing, invalid or expired token. 42501: row-level
    // security refused the row, which for this user's own data means the
    // session is not what the server expects.
    if (code == '401' || code == '403' || code == '42501') {
      return SyncErrorKind.unauthorized;
    }
    if (code.startsWith('PGRST30')) return SyncErrorKind.unauthorized;
    if (code.startsWith('5')) return SyncErrorKind.network;
    return SyncErrorKind.rejected;
  }
}
