import 'package:drift/drift.dart';

// The generated code refers to the enums stored in text columns.
import '../../features/accounts/domain/account.dart';
import '../../features/categories/domain/category.dart';

import '../error/failure.dart';
import '../error/result.dart';
import '../time/clock.dart';
import 'app_database.steps.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The local SQLite database, the app's source of truth. The UI reads only
/// from here; sync copies changes between this and the server.
@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Transactions,
    BudgetLimits,
    ExchangeRateCache,
    Outbox,
    SyncState,
    SyncConflicts,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor, {this.clock = const SystemClock()});

  final Clock clock;

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Each step is tested against the schema snapshots in drift_schemas/.
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.createTable(schema.syncState);
        await m.createTable(schema.syncConflicts);
      },
    ),
  );

  /// Now, as stored in `created_at` and `updated_at`.
  int nowMs() => clock.now().millisecondsSinceEpoch;

  /// Adds [recordId] of [entity] to the outbox, or moves it to the back of
  /// the queue with its retry state reset. Call inside the transaction that
  /// changes the record.
  Future<void> enqueue(String entity, String recordId) =>
      into(outbox).insertOnConflictUpdate(
        OutboxCompanion.insert(
          entity: entity,
          recordId: recordId,
          queuedAt: nowMs(),
          attempts: const Value(0),
          nextAttemptAt: const Value(null),
          lastError: const Value(null),
        ),
      );

  /// Runs [body] and turns database exceptions into a [StorageFailure].
  Future<Result<T>> guard<T>(Future<Result<T>> Function() body) async {
    try {
      return await body();
    } on Exception catch (e) {
      return Err(StorageFailure(e));
    }
  }
}
