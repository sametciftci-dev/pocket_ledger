/// The server side of sync: one table of records per entity, each with a
/// `seq` that grows with every write (see `supabase/migrations/`).
///
/// Records are plain JSON maps with the server's column names
/// (`snake_case`). Errors are thrown as [SyncException].
abstract interface class SyncRemote {
  /// Inserts or updates [records] of [table]. The server keeps the newer
  /// version of each record by `updated_at` (last writer wins), so pushing
  /// an older version is not an error; it is just not stored.
  Future<void> push(String table, List<Map<String, Object?>> records);

  /// Up to [limit] records of [table] with a `seq` above [afterSeq], in
  /// `seq` order. Tombstones (records with `deleted_at`) are included.
  Future<List<Map<String, Object?>>> pull(
    String table, {
    required int afterSeq,
    required int limit,
  });
}

/// Why a request to the sync server failed.
enum SyncErrorKind {
  /// No connection, a timeout or a server that did not answer.
  network,

  /// Not signed in, or the session expired.
  unauthorized,

  /// The server answered and refused the request, for example a record
  /// that breaks a check. Retrying the same request will fail again.
  rejected,
}

class SyncException implements Exception {
  const SyncException(this.kind, [this.message]);

  final SyncErrorKind kind;
  final String? message;

  @override
  String toString() => 'SyncException(${kind.name}: ${message ?? ''})';
}
