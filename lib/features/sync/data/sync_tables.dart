import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

/// How one synced table is copied between the local database and the
/// server: the same name on both sides, columns in `camelCase` locally and
/// `snake_case` on the server.
final class SyncTable<T extends Table, R extends DataClass> {
  const SyncTable(this.table, this.fromJson);

  final TableInfo<T, R> table;

  /// The generated `fromJson` of the row class.
  final R Function(Map<String, dynamic> json) fromJson;

  String get name => table.actualTableName;

  GeneratedColumn<String> get _id =>
      table.columnsByName['id']! as GeneratedColumn<String>;

  /// The local row with [id], deleted or not.
  Future<R?> find(AppDatabase db, String id) =>
      (db.select(table)..where((_) => _id.equals(id))).getSingleOrNull();

  /// The local rows with these [ids], deleted or not.
  Future<List<R>> findAll(AppDatabase db, Iterable<String> ids) =>
      (db.select(table)..where((_) => _id.isIn(ids))).get();

  /// Inserts or replaces [row] without touching the outbox.
  Future<void> write(AppDatabase db, R row) =>
      db.into(table).insertOnConflictUpdate(row as Insertable<R>);

  /// [row] as the server stores it.
  Map<String, Object?> toRemote(R row) => {
    for (final MapEntry(:key, :value) in row.toJson().entries)
      _snake(key): value,
  };

  /// A server record as a local row. Server-only columns (`user_id`,
  /// `seq`) are dropped.
  R fromRemote(Map<String, Object?> record) => fromJson({
    for (final MapEntry(:key, :value) in record.entries)
      if (key != 'user_id' && key != 'seq') _camel(key): value,
  });
}

/// Every synced table, in the order records are pulled: accounts and
/// categories before the transactions and limits that refer to them.
List<SyncTable> syncTables(AppDatabase db) => [
  SyncTable(db.accounts, AccountRow.fromJson),
  SyncTable(db.categories, CategoryRow.fromJson),
  SyncTable(db.transactions, TransactionRow.fromJson),
  SyncTable(db.budgetLimits, BudgetLimitRow.fromJson),
];

/// The updated_at of any synced row.
int updatedAtOf(DataClass row) => row.toJson()['updatedAt']! as int;

String _snake(String camel) =>
    camel.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

String _camel(String snake) =>
    snake.replaceAllMapped(RegExp('_([a-z])'), (m) => m[1]!.toUpperCase());
