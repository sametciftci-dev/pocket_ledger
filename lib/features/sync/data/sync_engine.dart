import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';

import '../../../core/database/app_database.dart';
import '../domain/sync_remote.dart';
import 'sync_tables.dart';

/// What one sync run did.
final class SyncReport with Equatable {
  const SyncReport({
    this.pushed = 0,
    this.pulled = 0,
    this.conflicts = 0,
    this.error,
  });

  /// Records sent to the server.
  final int pushed;

  /// Records received from the server and written locally.
  final int pulled;

  /// Local changes replaced by a newer version from another device.
  final int conflicts;

  /// Why the run stopped early, if it did. Changes that were not sent stay
  /// in the outbox and are retried later.
  final SyncException? error;

  bool get ok => error == null;

  @override
  List<Object?> get props => [pushed, pulled, conflicts, error?.kind];
}

/// Copies changes between the local database and the server.
///
/// 1. **Pull**: per table, the records with a `seq` above the last one seen.
///    The newer version wins (by `updated_at`). If a local change still
///    waiting in the outbox loses, both versions go to the conflict log.
/// 2. **Push**: the records in the outbox that are due go to the server in
///    batches. An entry is removed only if the record did not change again
///    while it was being sent. A failed batch is retried later, waiting
///    longer after each failure (exponential backoff with jitter).
///
/// Records written by a pull do not go into the outbox, so they are not
/// sent back. Runs must not overlap; the caller serializes them.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.remote,
    Random? random,
    this.batchSize = 200,
  }) : _random = random ?? Random();

  final AppDatabase db;
  final SyncRemote remote;
  final int batchSize;
  final Random _random;

  late final List<SyncTable> _tables = syncTables(db);

  static const _ownerKey = 'owner';
  static const _lastSyncedKey = 'last_synced_at';
  static String _seqKey(String table) => 'seq:$table';

  /// The wait before retry number [attempt] (1 for the first retry):
  /// 5 s, 10 s, 20 s … up to one hour, each ±20% so that many devices
  /// coming back online do not retry at the same moment.
  Duration backoff(int attempt) {
    final base = 5000 * pow(2, min(attempt - 1, 10));
    final capped = min(base, const Duration(hours: 1).inMilliseconds);
    final jitter = 0.8 + _random.nextDouble() * 0.4;
    return Duration(milliseconds: (capped * jitter).round());
  }

  /// Makes the local data belong to [userId] before the first sync.
  ///
  /// Data made before anyone signed in is adopted by the first user and
  /// pushed. Data of another user is never pushed into this account: it is
  /// removed first. Returns true if local data was removed.
  Future<bool> prepareFor(String userId) => db.transaction(() async {
    final owner = await _get(_ownerKey);
    if (owner == userId) return false;
    final wiped = owner != null;
    if (wiped) await clearLocalData();
    await _set(_ownerKey, userId);
    return wiped;
  });

  /// Removes every synced record, the outbox, the conflict log and the
  /// sync state, for example after signing out. Cached exchange rates stay.
  Future<void> clearLocalData() => db.transaction(() async {
    for (final t in _tables) {
      await db.delete(t.table).go();
    }
    await db.delete(db.outbox).go();
    await db.delete(db.syncConflicts).go();
    await db.delete(db.syncState).go();
  });

  /// How many records wait in the outbox, now and after every change.
  Stream<int> watchPending() => _count(db.outbox);

  /// How many records wait in the outbox now.
  Future<int> pendingCount() => _countQuery(db.outbox).getSingle();

  /// How many conflicts are in the log.
  Stream<int> watchConflicts() => _count(db.syncConflicts);

  Stream<int> _count(TableInfo<Table, Object?> table) =>
      _countQuery(table).watchSingle();

  Selectable<int> _countQuery(TableInfo<Table, Object?> table) {
    final count = countAll();
    return (db.selectOnly(
      table,
    )..addColumns([count])).map((row) => row.read(count)!);
  }

  /// When the last complete sync finished, or null.
  Future<DateTime?> lastSyncedAt() async {
    final value = await _get(_lastSyncedKey);
    return value == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(int.parse(value), isUtc: true);
  }

  /// Pulls, then pushes. Stops at the first network or sign-in error; a
  /// record the server rejects is skipped (and retried with backoff) so it
  /// cannot hold up the others.
  Future<SyncReport> sync() async {
    var pushed = 0;
    var pulled = 0;
    var conflicts = 0;
    SyncException? rejected;
    try {
      // Pull first: a local change that is older than the server's
      // version is found while it is still in the outbox, so it can be
      // logged as a conflict. Pushed first, the server would drop it
      // without a trace.
      for (final table in _tables) {
        final (n, c) = await _pull(table);
        pulled += n;
        conflicts += c;
      }
      final push = await _push();
      pushed = push.sent;
      rejected = push.rejected;
    } on SyncException catch (e) {
      return SyncReport(
        pushed: pushed,
        pulled: pulled,
        conflicts: conflicts,
        error: e,
      );
    }
    if (rejected == null) await _set(_lastSyncedKey, '${db.nowMs()}');
    return SyncReport(
      pushed: pushed,
      pulled: pulled,
      conflicts: conflicts,
      error: rejected,
    );
  }

  Future<({int sent, SyncException? rejected})> _push() async {
    final now = db.nowMs();
    final due =
        await (db.select(db.outbox)
              ..where(
                (o) =>
                    o.nextAttemptAt.isNull() |
                    o.nextAttemptAt.isSmallerOrEqualValue(now),
              )
              ..orderBy([(o) => OrderingTerm.asc(o.queuedAt)]))
            .get();
    var sent = 0;
    SyncException? rejected;
    for (final table in _tables) {
      final entries = due.where((e) => e.entity == table.name).toList();
      for (var i = 0; i < entries.length; i += batchSize) {
        final batch = entries.skip(i).take(batchSize).toList();
        final rows = await table.findAll(db, batch.map((e) => e.recordId));
        final found = {for (final r in rows) r.toJson()['id']! as String: r};
        // An entry without a record cannot be sent; drop it.
        for (final e in batch.where((e) => !found.containsKey(e.recordId))) {
          await _dequeue(e);
        }
        if (rows.isEmpty) continue;
        try {
          await remote.push(table.name, [
            for (final r in rows) table.toRemote(r),
          ]);
        } on SyncException catch (e) {
          await _scheduleRetry(batch, e);
          if (e.kind != SyncErrorKind.rejected) rethrow;
          rejected = e;
          continue;
        }
        for (final e in batch) {
          final row = found[e.recordId];
          if (row != null) await _dequeueIfUnchanged(e, updatedAtOf(row));
        }
        sent += rows.length;
      }
    }
    return (sent: sent, rejected: rejected);
  }

  /// Removes [entry] unless the record was saved again during the push:
  /// then saving re-queued it, and the newer state still has to go out.
  Future<void> _dequeueIfUnchanged(OutboxRow entry, int pushedUpdatedAt) =>
      db.transaction(() async {
        final table = _tables.firstWhere((t) => t.name == entry.entity);
        final row = await table.find(db, entry.recordId);
        if (row != null && updatedAtOf(row) != pushedUpdatedAt) return;
        await (db.delete(db.outbox)..where(
              (o) =>
                  o.entity.equals(entry.entity) &
                  o.recordId.equals(entry.recordId) &
                  o.queuedAt.equals(entry.queuedAt),
            ))
            .go();
      });

  Future<void> _dequeue(OutboxRow entry) =>
      (db.delete(db.outbox)..where(
            (o) =>
                o.entity.equals(entry.entity) &
                o.recordId.equals(entry.recordId),
          ))
          .go();

  Future<void> _scheduleRetry(List<OutboxRow> batch, SyncException e) async {
    final now = db.nowMs();
    for (final entry in batch) {
      final attempts = entry.attempts + 1;
      await (db.update(db.outbox)..where(
            (o) =>
                o.entity.equals(entry.entity) &
                o.recordId.equals(entry.recordId) &
                o.queuedAt.equals(entry.queuedAt),
          ))
          .write(
            OutboxCompanion(
              attempts: Value(attempts),
              nextAttemptAt: Value(now + backoff(attempts).inMilliseconds),
              lastError: Value(e.toString()),
            ),
          );
    }
  }

  /// Pulls [table] page by page; returns records written and conflicts.
  Future<(int, int)> _pull(SyncTable table) async {
    var written = 0;
    var conflicts = 0;
    var cursor = int.parse(await _get(_seqKey(table.name)) ?? '0');
    while (true) {
      final page = await remote.pull(
        table.name,
        afterSeq: cursor,
        limit: batchSize,
      );
      if (page.isEmpty) break;
      await db.transaction(() async {
        for (final record in page) {
          switch (await _apply(table, record)) {
            case _Applied.written:
              written++;
            case _Applied.conflict:
              written++;
              conflicts++;
            case _Applied.skipped:
              break;
          }
          cursor = max(cursor, (record['seq']! as num).toInt());
        }
        await _set(_seqKey(table.name), '$cursor');
      });
      if (page.length < batchSize) break;
    }
    return (written, conflicts);
  }

  Future<_Applied> _apply(SyncTable table, Map<String, Object?> record) async {
    final remoteRow = table.fromRemote(record);
    final id = record['id']! as String;
    final local = await table.find(db, id);
    if (local == null) {
      await table.write(db, remoteRow);
      return _Applied.written;
    }
    // Equal timestamps: the same version, usually our own push coming back.
    if (updatedAtOf(remoteRow) <= updatedAtOf(local)) return _Applied.skipped;

    final pending =
        await (db.select(db.outbox)..where(
              (o) => o.entity.equals(table.name) & o.recordId.equals(id),
            ))
            .getSingleOrNull();
    await table.write(db, remoteRow);
    if (pending == null) return _Applied.written;

    // A local change that was not sent yet lost to a newer one.
    await _dequeue(pending);
    await db
        .into(db.syncConflicts)
        .insert(
          SyncConflictsCompanion.insert(
            entity: table.name,
            recordId: id,
            localJson: jsonEncode(table.toRemote(local)),
            remoteJson: jsonEncode(table.toRemote(remoteRow)),
            detectedAt: db.nowMs(),
          ),
        );
    return _Applied.conflict;
  }

  Future<String?> _get(String key) async => (await (db.select(
    db.syncState,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _set(String key, String value) => db
      .into(db.syncState)
      .insertOnConflictUpdate(
        SyncStateCompanion.insert(key: key, value: value),
      );
}

enum _Applied { written, conflict, skipped }
