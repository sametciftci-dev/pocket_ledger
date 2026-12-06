import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/ids/id_generator.dart';
import 'package:pocket_ledger/core/time/clock.dart';

/// A fresh in-memory database. Each test gets its own.
AppDatabase testDatabase(Clock clock) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // Streams close at once instead of on a timer, as drift recommends for
  // widget tests, whose fake clock would otherwise hold them open.
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
    clock: clock,
  );
}

/// Predictable ids: `id-1`, `id-2`, ...; [idFor] stays a real UUID v5.
class SequentialIds implements IdGenerator {
  var _next = 0;

  @override
  String newId() => 'id-${++_next}';

  @override
  String idFor(String name) => const UuidGenerator().idFor(name);
}
