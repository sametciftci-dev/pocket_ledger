import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// Opens the app's database file on mobile, or IndexedDB / OPFS storage on
/// the web, where SQLite runs as WebAssembly (files in `web/`).
QueryExecutor openConnection() => driftDatabase(
  name: 'pocket_ledger',
  web: DriftWebOptions(
    sqlite3Wasm: Uri.parse('sqlite3.wasm'),
    driftWorker: Uri.parse('drift_worker.js'),
  ),
);
