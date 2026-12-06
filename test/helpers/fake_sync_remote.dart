import 'package:pocket_ledger/features/sync/domain/sync_remote.dart';

/// An in-memory sync server that follows the rules of the Supabase
/// migration: one growing `seq` for every write, and an older `updated_at`
/// never replaces a newer one.
class FakeSyncRemote implements SyncRemote {
  final Map<String, Map<String, Map<String, Object?>>> tables = {};
  var _seq = 0;

  /// Thrown by the next request instead of answering, then cleared.
  SyncException? failNext;

  /// While true, every request fails with a network error.
  var offline = false;

  /// Thrown by every push to this table.
  final Map<String, SyncException> rejectTable = {};

  final List<String> calls = [];

  Map<String, Object?>? record(String table, String id) => tables[table]?[id];

  @override
  Future<void> push(String table, List<Map<String, Object?>> records) async {
    calls.add('push $table ${records.length}');
    _maybeFail();
    if (rejectTable[table] case final e?) throw e;
    final rows = tables.putIfAbsent(table, () => {});
    for (final r in records) {
      final id = r['id']! as String;
      final old = rows[id];
      if (old != null &&
          (r['updated_at']! as int) < (old['updated_at']! as int)) {
        continue;
      }
      rows[id] = {...r, 'user_id': 'user-1', 'seq': ++_seq};
    }
  }

  @override
  Future<List<Map<String, Object?>>> pull(
    String table, {
    required int afterSeq,
    required int limit,
  }) async {
    calls.add('pull $table $afterSeq');
    _maybeFail();
    final rows =
        (tables[table]?.values ?? const <Map<String, Object?>>[])
            .where((r) => (r['seq']! as int) > afterSeq)
            .toList()
          ..sort((a, b) => (a['seq']! as int).compareTo(b['seq']! as int));
    return rows.take(limit).map((r) => {...r}).toList();
  }

  void _maybeFail() {
    if (offline) throw const SyncException(SyncErrorKind.network);
    final e = failNext;
    failNext = null;
    if (e != null) throw e;
  }
}
