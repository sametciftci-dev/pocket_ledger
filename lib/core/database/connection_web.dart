import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:flutter/foundation.dart';

/// SQLite as WebAssembly (`web/sqlite3.wasm`), stored in the browser as
/// the database [file].
///
/// Drift picks the best storage the browser supports, but a browser can
/// report a feature and still block it (for example network access from
/// shared workers in some embedded browsers). Then the app would not start.
/// So every available storage is tried in order of preference, ending with
/// an in-memory database: the demo always opens, and keeps its data when
/// the browser allows it.
QueryExecutor openConnection(String file) => DatabaseConnection.delayed(
  Future(() async {
    final probed = await WasmDatabase.probe(
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.js'),
      databaseName: file,
    );
    final existing = {
      for (final (api, name) in probed.existingDatabases)
        if (name == file) api,
    };
    final candidates = probed.availableStorages.toList()
      ..sort((a, b) {
        // A database that already exists keeps its storage, so no data is
        // left behind; otherwise drift's order of preference.
        final aExists = existing.contains(a.storageApi) ? 0 : 1;
        final bExists = existing.contains(b.storageApi) ? 0 : 1;
        return aExists != bExists ? aExists - bExists : a.index - b.index;
      });
    if (!candidates.contains(WasmStorageImplementation.inMemory)) {
      candidates.add(WasmStorageImplementation.inMemory);
    }

    Object? lastError;
    for (final storage in candidates) {
      try {
        // A storage can be reported as available and still fail on first
        // use, so a throwaway database is opened and queried first. (The
        // real connection cannot be used for this: the app's database runs
        // its migrations when it opens it.)
        if (storage != WasmStorageImplementation.inMemory) {
          final probe = await probed.open(storage, '${file}_probe');
          await probe.executor.ensureOpen(_Probe());
          await probe.executor.runSelect('SELECT 1', const []);
          await probe.executor.close();
        }
        final connection = await probed.open(storage, file);
        debugPrint('Database storage: ${storage.name}');
        return connection;
      } catch (e) {
        debugPrint('Database storage ${storage.name} failed: $e');
        lastError = e;
      }
    }
    throw StateError('No database storage works: $lastError');
  }),
);

/// The minimum a [QueryExecutorUser] needs to open the probe database.
class _Probe extends QueryExecutorUser {
  @override
  int get schemaVersion => 0;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
