import 'package:drift/drift.dart';

import '../../features/accounts/domain/account.dart';
import '../../features/categories/domain/category.dart';

/// Columns every synced table has.
///
/// - `id`: a UUID made on the device, so records can be created offline
///   without asking the server for an id.
/// - `updated_at`: milliseconds since the epoch, UTC. Sync uses it to pick
///   the newer version of a record (last writer wins).
/// - `deleted_at`: set instead of deleting the row (a tombstone), so a
///   deletion can be synced to other devices.
///
/// There are no foreign keys: during sync a transaction can arrive before
/// its account. Repositories check references when the user saves.
mixin SyncColumns on Table {
  TextColumn get id => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('AccountRow')
class Accounts extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get type => textEnum<AccountType>()();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  IntColumn get openingBalanceMinor => integer()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

@DataClassName('CategoryRow')
class Categories extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get kind => textEnum<EntryKind>()();
  TextColumn get icon => text()();
  IntColumn get colorIndex => integer()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

@DataClassName('TransactionRow')
@TableIndex(name: 'transactions_date', columns: {#date})
@TableIndex(name: 'transactions_account', columns: {#accountId})
class Transactions extends Table with SyncColumns {
  TextColumn get accountId => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get kind => textEnum<EntryKind>()();

  /// Positive, in minor units of [currency].
  IntColumn get amountMinor => integer()();

  /// The account's currency, copied so sums can group without a join.
  TextColumn get currency => text().withLength(min: 3, max: 3)();

  /// The calendar date as `yyyymmdd`; see `LocalDate`.
  IntColumn get date => integer()();
  TextColumn get note => text().withDefault(const Constant(''))();
}

/// One row per category and month. The id is derived from both (a UUID v5),
/// so two devices setting the same limit offline write the same record and
/// sync keeps the newer value instead of a duplicate.
@DataClassName('BudgetLimitRow')
@TableIndex(name: 'budget_limits_month', columns: {#month})
class BudgetLimits extends Table with SyncColumns {
  TextColumn get categoryId => text()();

  /// `yyyymm`; see `YearMonth`.
  IntColumn get month => integer()();
  IntColumn get limitMinor => integer()();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
}

/// Cached exchange rates against the euro. Not synced.
@DataClassName('RateRow')
class ExchangeRateCache extends Table {
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  RealColumn get rate => real()();

  /// The publication day, `yyyy-mm-dd`.
  TextColumn get date => text()();

  /// When the rates were downloaded, ms since the epoch, UTC.
  IntColumn get fetchedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {currency};
}

/// Records changed on this device and not yet sent to the server.
///
/// One row per record, not per change: saving a record three times offline
/// sends its latest state once. Each repository write updates the record and
/// this table in one database transaction, so neither can happen alone.
@DataClassName('OutboxRow')
class Outbox extends Table {
  /// The table name, such as `transactions`.
  TextColumn get entity => text()();
  TextColumn get recordId => text()();
  IntColumn get queuedAt => integer()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// After a failed push: when to try again (ms since the epoch, UTC).
  IntColumn get nextAttemptAt => integer().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {entity, recordId};
}

/// Small values the sync engine keeps between runs, by key: the last pulled
/// `seq` per table and the user the local data belongs to. Not synced.
@DataClassName('SyncStateRow')
class SyncState extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Local changes that lost to a newer version from another device (last
/// writer wins). Both versions are kept as JSON so the user can see what
/// was replaced. Not synced.
@DataClassName('SyncConflictRow')
class SyncConflicts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entity => text()();
  TextColumn get recordId => text()();

  /// The local version that was replaced.
  TextColumn get localJson => text()();

  /// The version from the server that was kept.
  TextColumn get remoteJson => text()();

  /// When the conflict was found (ms since the epoch, UTC).
  IntColumn get detectedAt => integer()();
}
