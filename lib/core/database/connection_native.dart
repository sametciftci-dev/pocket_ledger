import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// The database file in the app's documents directory.
QueryExecutor openConnection() => driftDatabase(name: 'pocket_ledger');
